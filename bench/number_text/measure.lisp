;;;; Counts the instructions that turn numbers into text and back in four languages, and writes
;;;; bench/numbers/number_text.json. The word is an empty folder for the programs.

(defpackage #:ves-website/bench/number_text/measure
  (:use #:common-lisp)
  (:import-from #:ves-website/bench/build/image-size #:read-loaded-size)
  (:import-from #:ves-website/bench/build/projects #:*arm-emulator* #:count-instructions)
  (:import-from #:ves-website/bench/number_text/decimals #:*double* #:*single* #:read-float-bits)
  (:import-from #:ves-website/bench/number_text/inputs
                #:read-inputs #:take-first-inputs #:write-inputs)
  (:import-from #:ves-website/bench/number_text/programs
                #:*languages* #:build-text-program #:find-write-job)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/json #:field #:make-object #:write-json)
  (:import-from #:ves-website/builder/common/texts #:split-words)
  (:import-from #:ves-website/tools/running/commands #:run-or-stop)
  (:export #:main))

(in-package #:ves-website/bench/number_text/measure)

(defparameter *few* 20)
(defparameter *many* 220)
(defparameter *empty-job* 0)
(defparameter *all-jobs* 7)

;; The number of a job, its title, the numbers that it has to give, and the format of its texts.
(defparameter *jobs*
  `((1 "f32 to text" "singles" ,*single*) (2 "f64 to text" "doubles" ,*double*)
    (3 "u64 to text" "wholes" nil) (4 "text to f32" "singles" nil)
    (5 "text to f64" "doubles" nil) (6 "text to u64" "wholes" nil)))

(defun is-right (lines wanted-numbers float-format)
  "Whether each text gives its number back, or each number is the nearest to its text."
  (equal wanted-numbers
         (loop for line in lines
               collect (if float-format
                           (read-float-bits line float-format)
                           (parse-integer line)))))

(defun count-call (folder language inputs job)
  "The mean instructions of a call, with those of the loop."
  (flet ((count-program (count)
           (count-instructions (build-text-program language folder inputs job count nil)
                               (merge-pathnames "trace" folder))))
    (/ (- (count-program *many*) (count-program *few*))
       (- *many* *few*))))

(defun print-lines (folder language inputs job)
  "What the program prints for all numbers. A last line with the sum is left out."
  (let ((program (build-text-program language folder inputs job *many* t)))
    (subseq (split-words (run-or-stop (append *arm-emulator* (list program)))) 0 *many*)))

(defun find-mean-length (lines)
  "The mean count of letters, with one digit behind the point."
  (/ (round (* 10 (reduce #'+ (mapcar #'length lines))) *many*) 10d0))

(defun make-job-row (job language count lines inputs)
  (destructuring-bind (title wanted-name float-format) (rest (assoc job *jobs*))
    (let ((row (make-object "job" title
                            "language" language
                            "instructions" (nth-value 0 (round count))
                            "right" (is-right lines (field inputs wanted-name) float-format))))
      (when float-format
        (setf (gethash "letters" row) (find-mean-length lines)))

      row)))

(defun measure-language (folder language inputs)
  "In Ves the program that reads a text writes it first, so that part comes off."
  (let ((counts '()))
    (loop for (job) in *jobs*
          for lines = (print-lines folder language inputs job)
          for full-count = (count-call folder language inputs job)
          for write-job = (and (string= language "Ves") (find-write-job job))
          for count = (- full-count (if write-job (cdr (assoc write-job counts)) 0))
          do (push (cons job count) counts)
          collect (make-job-row job language count lines inputs))))

(defun measure-set (work-folder set-name)
  "The rows of all languages for one set of numbers."
  (let ((folder (merge-pathnames (uiop:strcat set-name "/") work-folder))
        (inputs (read-inputs set-name)))
    (write-inputs folder inputs)

    (loop for language in *languages*
          append (loop for row in (measure-language folder language inputs)
                       do (setf (gethash "numbers" row) set-name)
                          (format t "~a ~a ~a ~d~%" set-name language (field row "job")
                                  (field row "instructions"))
                          (finish-output)
                       collect row))))

(defun measure-sizes (work-folder)
  "The bytes that all six calls add to a program with one number of each kind."
  (let ((folder (merge-pathnames "one/" work-folder))
        (inputs (take-first-inputs (read-inputs "any"))))
    (write-inputs folder inputs)

    (loop for language in *languages*
          collect (flet ((measure-job (job)
                           (read-loaded-size
                            (build-text-program language folder inputs job 1 nil))))
                    (make-object "job" "all six"
                                 "language" language
                                 "bytes" (- (measure-job *all-jobs*) (measure-job *empty-job*)))))))

(defun main (words)
  (let* ((work-folder (uiop:ensure-directory-pathname (first words)))
         (rows (append (measure-set work-folder "any") (measure-set work-folder "short")))
         (sizes (measure-sizes work-folder)))
    (cond ((every (lambda (row) (field row "right")) rows)
           (write-json (locate "bench/numbers/number_text.json") (append rows sizes))
           t)

          (t
           (format t "a wrong answer, so nothing is written~%")
           nil))))
