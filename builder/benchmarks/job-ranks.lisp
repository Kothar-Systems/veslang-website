;;;; Where Ves comes among the builds of a benchmark program.

(defpackage #:ves-website/builder/benchmarks/job-ranks
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all)
  (:import-from #:ves-website/builder/benchmarks/job-times
                #:find-ves-time #:is-tie #:rank-times #:split-build)
  (:import-from #:ves-website/builder/common/numbers #:divide #:format-fixed)
  (:export #:describe-place))

(in-package #:ves-website/builder/benchmarks/job-ranks)

(defparameter *places* '("first" "second" "third" "fourth" "fifth" "sixth" "last"))

;; Two runs of one build can differ by this factor, so times within it are level.
(defparameter *spread* 107/100)

(defun describe-build (build)
  (multiple-value-bind (language compiler) (split-build build)
    (if (member language '("C" "C++") :test #'string=)
        (regex-replace-all "(-O\\d)"
                           (format nil "~a from ~a" language compiler)
                           "<code>\\1</code>")
        language)))

(defun is-level (time other-time)
  (<= (max time other-time) (* (min time other-time) *spread*)))

(defun list-level-builds (ranked ves-time)
  (loop for (time . build) in ranked
        when (and (string/= build "Ves") (is-level time ves-time))
          collect (describe-build build)))

(defun name-ves-place (ranked ves-time)
  (nth (count-if (lambda (rank) (< (* (car rank) *spread*) ves-time)) ranked) *places*))

(defun describe-distance (ranked ves-time)
  (destructuring-bind (fastest-time . fastest-build) (first ranked)
    (let ((level-builds (list-level-builds ranked ves-time)))
      (format nil "~a is the fastest. Ves comes ~a of seven~@[, level with ~{~a~^ and ~}~], ~
                   and takes ~a times as long."
              (describe-build fastest-build)
              (name-ves-place ranked ves-time)
              level-builds
              (format-fixed (divide ves-time fastest-time) 1)))))

(defun describe-place (job)
  (let* ((ranked (rank-times job))
         (ves-time (find-ves-time ranked)))
    (cond ((is-tie job) "All seven tie.")
          ((= ves-time (car (first ranked))) "Ves is the fastest of the seven.")
          (t (describe-distance ranked ves-time)))))
