;;;; Writes bench/numbers/time.json with the best time of several passes, and prints how far they
;;;; lie apart. The word is a folder with the files time-1.json, time-2.json and so on.

(defpackage #:ves-website/bench/merge-times
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/json
                #:field #:list-keys #:make-object #:read-json #:write-json)
  (:import-from #:ves-website/builder/common/numbers #:format-fixed)
  (:export #:main))

(in-package #:ves-website/bench/merge-times)

(defparameter *noted-gap* 5/100)

;; How much longer the slowest pass of a program took than its best, as a share of it.
(defstruct gap
  share job build)

(defun read-passes (folder)
  (let ((passes (mapcar #'read-json (directory (merge-pathnames "time-*.json" folder)))))
    (when (null (rest passes))
      (error "~a needs two passes or more" folder))

    passes))

(defun list-times (passes job build)
  (loop for pass in passes
        collect (field (field pass job) build)))

(defun pick-best-times (passes)
  (let ((best-times (make-object)))
    (dolist (job (list-keys (first passes)))
      (setf (gethash job best-times)
            (apply #'make-object
                   (loop for build in (list-keys (field (first passes) job))
                         collect build
                         collect (reduce #'min (list-times passes job build))))))

    best-times))

(defun find-gaps (passes)
  "The widest gap first."
  (let ((gaps (loop for job in (list-keys (first passes))
                    append (loop for build in (list-keys (field (first passes) job))
                                 for times = (list-times passes job build)
                                 for share = (1- (/ (reduce #'max times) (reduce #'min times)))
                                 collect (make-gap :share share :job job :build build)))))
    (sort gaps #'> :key #'gap-share)))

(defun print-gaps (gaps)
  (flet ((write-percent (gap)
           (format-fixed (* 100 (gap-share gap)) 1)))
    (format t "half of the times change by ~a % or less from pass to pass~%"
            (write-percent (nth (floor (length gaps) 2) gaps)))

    (dolist (gap gaps)
      (when (> (gap-share gap) *noted-gap*)
        (format t "~a % ~a ~a~%" (write-percent gap) (gap-job gap) (gap-build gap))))))

(defun main (words)
  (let ((passes (read-passes (uiop:ensure-directory-pathname (first words)))))
    (print-gaps (find-gaps passes))
    (write-json (locate "bench/numbers/time.json") (pick-best-times passes))

    t))
