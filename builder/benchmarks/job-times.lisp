;;;; The time that each build of a benchmark program takes on one computer, in nanoseconds.

(defpackage #:ves-website/builder/benchmarks/job-times
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/benchmarks/figures
                #:add-unit #:make-bars #:make-figure-cell #:make-figure-row #:make-figure-table)
  (:import-from #:ves-website/builder/benchmarks/jobs #:find-job #:link-job)
  (:import-from #:ves-website/builder/benchmarks/results #:read-rows)
  (:import-from #:ves-website/builder/common/json #:field #:list-keys #:list-pairs #:list-values)
  (:import-from #:ves-website/builder/common/numbers
                #:describe-difference #:divide #:find-geometric-mean #:format-count)
  (:import-from #:ves-website/builder/common/texts #:split-at-first)
  (:import-from #:ves-website/builder/html/html #:element)
  (:export #:find-mean-behind-best #:find-mean-time #:find-mean-time-without #:find-ves-time
           #:is-tie #:make-job-times #:make-time-pairs #:make-time-table #:rank-times
           #:split-build))

(in-package #:ves-website/builder/benchmarks/job-times)

(defparameter *times* (read-rows "time.json"))

;; The heading of a column and the name of its build in time.json.
(defparameter *builds*
  '(("Ves" . "Ves") ("GCC -O2" . "C GCC -O2") ("GCC -O3" . "C GCC -O3")
    ("Clang -O3" . "C Clang -O3") ("C++ -O2" . "C++ GCC -O2") ("Rust" . "Rust opt-level=3")
    ("Ada" . "Ada GNAT -O2")))

;; Two runs differ by a few percent, so builds that lie within 5 percent have no winner.
(defparameter *tie* 105/100)

(defun split-build (build)
  "The language of a build, and its compiler as a second value."
  (split-at-first " " build))

(defun find-time (job build)
  (nth-value 0 (round (rational (field (field *times* job) build)))))

(defun rank-times (job)
  "Pairs of the whole nanoseconds of a program and its build, the fastest first."
  (stable-sort (loop for (nil . build) in *builds*
                     collect (cons (find-time job build) build))
               #'<
               :key #'car))

(defun is-tie (job)
  (let ((times (mapcar #'car (rank-times job))))
    (<= (first (last times)) (* (first times) *tie*))))

(defun find-ves-time (ranked)
  (car (rassoc "Ves" ranked :test #'string=)))

(defun compare-times (times build)
  (divide (field times "Ves") (field times build)))

(defun find-mean-time (language mode)
  "How much more or less time than another build Ves takes, as the mean over the programs."
  (let ((build (format nil "~a ~a" language mode)))
    (describe-difference (find-geometric-mean (mapcar (lambda (times) (compare-times times build))
                                                      (list-values *times*)))
                         "less")))

(defun find-mean-time-without (left-out-job)
  "The mean time against GCC at -O2 when one of the programs does not count."
  (describe-difference (find-geometric-mean
                        (loop for (job . times) in (list-pairs *times*)
                              unless (string= job left-out-job)
                                collect (compare-times times "C GCC -O2")))
                       "less"))

(defun find-mean-behind-best ()
  "How much more time than the fastest build Ves takes, as the mean over the programs."
  (describe-difference (find-geometric-mean
                        (loop for times in (list-values *times*)
                              for best = (reduce #'min (list-values times))
                              collect (divide (field times "Ves") best)))
                       "less"))

(defun make-time-cells (job)
  (let* ((times (loop for (nil . build) in *builds*
                      collect (find-time job build)))
         (fastest (reduce #'min times))
         (has-winner (not (is-tie job))))
    (loop for time in times
          collect (make-figure-cell (add-unit (format-count time) "ns")
                                    (and has-winner (= time fastest))))))

(defun make-time-table ()
  (make-figure-table '("One round of")
                     (mapcar #'car *builds*)
                     (loop for job in (list-keys *times*)
                           collect (make-figure-row (link-job (find-job job))
                                                    (make-time-cells job)))))

(defun make-rival-row (time build)
  "The row of the bars for the fastest other build."
  (multiple-value-bind (language compiler) (split-build build)
    (list language
          (if (member language '("C" "C++") :test #'string=) compiler "")
          time)))

(defun make-time-pair (job)
  "Ves and the fastest other build."
  (let* ((ranked (rank-times job))
         (rival (find "Ves" ranked :key #'cdr :test #'string/=)))
    (element "section" nil
             (element "h3" nil (link-job (find-job job)))
             (make-bars (list (list "Ves" "" (find-ves-time ranked))
                              (make-rival-row (car rival) (cdr rival)))
                        "ns"))))

(defun make-time-pairs ()
  (element "div" '(:class "pairs") (mapcar #'make-time-pair (list-keys *times*))))

(defun make-job-times (job)
  (make-bars (loop for (time . build) in (rank-times job)
                   collect (multiple-value-bind (language compiler) (split-build build)
                             (list language compiler time)))
             "ns"))
