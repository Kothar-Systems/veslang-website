;;;; The figures of the Math page.

(defpackage #:ves-website/builder/benchmarks/math-results
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all)
  (:import-from #:ves-website/builder/benchmarks/figures
                #:format-steps #:make-bars #:make-figure-cell #:make-figure-row
                #:make-figure-table)
  (:import-from #:ves-website/builder/benchmarks/results #:count-work #:has-value #:read-rows)
  (:import-from #:ves-website/builder/common/json #:field #:list-pairs)
  (:import-from #:ves-website/builder/common/numbers
                #:describe-difference #:divide #:format-count #:format-fixed)
  (:import-from #:ves-website/builder/common/texts
                #:cut-start #:holds #:join-texts #:replace-text #:split-at-first)
  (:import-from #:ves-website/builder/html/html #:element)
  (:export #:count-faster-c #:count-math-functions #:count-missed-angles #:count-right-c
           #:describe-math-time #:make-angle-bars #:make-math-table #:make-math-times
           #:make-math-work #:make-short-math-table #:make-text-sizes #:make-text-table))

(in-package #:ves-website/builder/benchmarks/math-results)

(defparameter *answers* (read-rows "math.json"))
(defparameter *times* (read-rows "math_time.json"))
(defparameter *angle* (read-rows "angle_of.json"))
(defparameter *number-texts* (read-rows "number_text.json"))

(defparameter *short-titles* '("Sine" "Cosine" "e to the power x" "Natural logarithm"))
(defparameter *timed-ways* '(("after" . "One by one") ("beside" . "Overlapped")))

(defparameter *text-libraries*
  '(("Ves" . "") ("C" . "newlib") ("C++" . "std::to_chars") ("Rust" . "core")))

(defparameter *judged-rows*
  (remove-if-not (lambda (row)
                   (and (has-value row "platform" "x86-64") (field row "wrong")))
                 *answers*))

(defparameter *counted-rows* (remove-if-not #'count-work *answers*))

(defun list-unique (rows name)
  (remove-duplicates (mapcar (lambda (row) (field row name)) rows)
                     :test #'string=
                     :from-end t))

(defun pick-title (rows title)
  (remove-if-not (lambda (row) (has-value row "title" title)) rows))

(defun find-language (rows language)
  (find-if (lambda (row) (has-value row "language" language)) rows :from-end t))

(defun count-math-functions ()
  (format-count (length *answers*)))

(defun count-right-c ()
  "Counts the C functions on x86-64 that miss no input."
  (format-count (count-if (lambda (row)
                            (and (has-value row "language" "C") (zerop (field row "wrong"))))
                          *judged-rows*)))

(defun is-faster-c (row)
  (let ((ves-row (find-language (pick-title *counted-rows* (field row "title")) "Ves")))
    (< (round (count-work row)) (round (count-work ves-row)))))

(defun count-faster-c ()
  "Counts the functions where newlib with a float unit takes fewer instructions than Ves."
  (let ((unit-rows (remove-if-not (lambda (row) (holds "hardware" (field row "mode")))
                                  *counted-rows*)))
    (format nil "~d of the ~d" (count-if #'is-faster-c unit-rows) (length unit-rows))))

(defun make-judged-row (title)
  (let* ((rows (pick-title *judged-rows* title))
         (ves-row (find-language rows "Ves"))
         (c-row (find-language rows "C"))
         (least-wrong (reduce #'min (mapcar (lambda (row) (field row "wrong")) rows))))
    (element "tr" nil
             (element "td" nil title)
             (element "td" '(:class "num call") (field c-row "call"))
             (make-figure-cell (format-count (field ves-row "inputs")))
             (loop for wrong in (list (field ves-row "wrong") (field c-row "wrong"))
                   collect (make-figure-cell (format-count wrong) (= wrong least-wrong))))))

(defun make-math-table (&optional (titles (list-unique *judged-rows* "title")))
  "The inputs that each library misses."
  (make-figure-table '("Function" "In C")
                     '("Inputs tried" "Inputs Ves missed" "Inputs C missed")
                     (mapcar #'make-judged-row titles)))

(defun make-short-math-table ()
  (make-math-table *short-titles*))

(defun name-library (mode)
  (let ((library (cut-start "GCC -O2, " mode)))
    (replace-text (replace-text library "newlib, hardware float" "float unit")
                  "newlib, software float"
                  "no float unit")))

(defun name-math-build (row)
  (let ((language (field row "language")))
    (if (string= language "Ves")
        language
        (format nil "~a, ~a" language (name-library (field row "mode"))))))

(defun make-work-cell (work least-work)
  (if work
      (make-figure-cell (format-steps (round work)) (= work least-work))
      (make-figure-cell "no such function")))

(defun make-work-row (title builds)
  (let* ((rows (pick-title *counted-rows* title))
         (least-work (reduce #'min (mapcar #'count-work rows))))
    (make-figure-row title
                     (loop for build in builds
                           for row = (find build rows :key #'name-math-build :test #'string=)
                           collect (make-work-cell (and row (count-work row)) least-work)))))

(defun list-math-builds ()
  "Ves first, and the others by their names."
  (let ((names (remove-duplicates (mapcar #'name-math-build *counted-rows*) :test #'string=)))
    (cons "Ves" (sort (remove "Ves" names :test #'string=) #'string<))))

(defun make-math-work ()
  "The instructions of one call on Thumb."
  (let ((builds (list-math-builds)))
    (make-figure-table '("Function")
                       builds
                       (loop for title in (list-unique *counted-rows* "title")
                             collect (make-work-row title builds)))))

(defun read-range (row way)
  (field row (uiop:strcat way "_range")))

(defun is-always-faster (row way)
  "Whether Ves took less time than glibc in every pass, by more than 5 percent."
  (< (second (read-range row way)) 0.95d0))

(defun is-always-slower (row way)
  (> (first (read-range row way)) 1.05d0))

(defun make-time-row (row)
  (element "tr" nil
           (element "td" nil (field row "title"))
           (element "td" '(:class "num call") (field row "call"))
           (loop for (way) in *timed-ways*
                 collect (make-figure-cell (describe-difference (field row way) "less")
                                           (is-always-faster row way)))))

(defun make-math-times ()
  "How much more or less time than glibc one call takes on this computer."
  (make-figure-table '("Function" "In C")
                     (mapcar #'cdr *timed-ways*)
                     (mapcar #'make-time-row *times*)))

(defun describe-timed-way (way label)
  (let* ((slower-count (count-if (lambda (row) (is-always-slower row way)) *times*))
         (faster-count (count-if (lambda (row) (is-always-faster row way)) *times*))
         (close-count (- (length *times*) slower-count faster-count)))
    (format nil "~a, C is faster on ~d of the ~d and Ves on ~d, and ~a too close to call."
            label
            slower-count
            (length *times*)
            faster-count
            (if (> close-count 1) (format nil "~d are" close-count) "one is"))))

(defun describe-math-time ()
  (join-texts " " (loop for (way . label) in *timed-ways*
                        collect (describe-timed-way way label))))

(defun count-missed-angles ()
  "How often newlib gives another f32 than the closest one."
  (let ((share (divide (field (field *angle* "missed") "C, newlib") (field *angle* "pairs"))))
    (format nil "~a percent" (format-fixed (* share 100) 0))))

(defun make-angle-bars ()
  "The instructions of one call, for Ves and for C with and without a float unit."
  (make-bars (loop for (build . count) in (stable-sort (list-pairs (field *angle* "instructions"))
                                                       #'<
                                                       :key #'cdr)
                   collect (multiple-value-bind (language float-unit) (split-at-first ", " build)
                             (list language float-unit count)))
             "instr."))

(defun make-text-row (job rows)
  (let* ((counts (loop for row in rows
                       when (has-value row "job" job)
                         collect (field row "instructions")))
         (least-count (reduce #'min counts))
         (marked-job (regex-replace-all "[fu]\\d\\d" job "<code>\\&</code>")))
    (make-figure-row (replace-text marked-job "text to" "Text to")
                     (loop for count in counts
                           collect (make-figure-cell (format-steps count)
                                                     (= count least-count))))))

(defun make-text-table (numbers)
  "The instructions of one call for each way between a number and its text."
  (let ((rows (remove-if-not (lambda (row) (has-value row "numbers" numbers)) *number-texts*)))
    (make-figure-table '("Call")
                       (list-unique rows "language")
                       (loop for job in (list-unique rows "job")
                             collect (make-text-row job rows))
                       "figures four")))

(defun make-text-sizes ()
  "What a program grows by when it uses all six calls."
  (let ((rows (remove-if-not (lambda (row) (field row "bytes")) *number-texts*)))
    (make-bars (loop for row in (stable-sort rows #'< :key (lambda (row) (field row "bytes")))
                     for language = (field row "language")
                     collect (list language
                                   (cdr (assoc language *text-libraries* :test #'string=))
                                   (field row "bytes")))
               "bytes")))
