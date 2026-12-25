;;;; The results of the benchmarks and how to pick from them.

(defpackage #:ves-website/builder/benchmarks/results
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/json #:field #:read-json)
  (:import-from #:ves-website/builder/common/numbers #:format-count)
  (:export #:*results* #:count-bytes #:count-results #:count-work #:has-value #:pick-rows
           #:read-rows))

(in-package #:ves-website/builder/benchmarks/results)

(defun read-rows (name)
  (read-json (locate "bench/numbers/" name)))

(defun has-value (row name value)
  (equal (field row name) value))

(defun is-old-ves (row)
  "The raw numbers also hold the builds of an earlier compiler."
  (and (has-value row "language" "Ves")
       (not (has-value row "mode" "current"))))

(defun list-ves-platforms (rows)
  (loop for row in rows
        when (has-value row "mode" "current")
          collect (field row "platform")))

(defun list-comparable-rows (rows)
  "The results on the platforms that Ves has one for."
  (let ((platforms (list-ves-platforms rows)))
    (remove-if-not (lambda (row)
                     (and (not (is-old-ves row))
                          (member (field row "platform") platforms :test #'string=)))
                   rows)))

(defparameter *results*
  (list-comparable-rows (append (read-rows "results.json") (read-rows "instructions.json"))))

(defun count-results ()
  (format-count (length *results*)))

(defun count-work (row)
  "Instructions. NIL for a build that nobody counted."
  (field row "instructions"))

(defun count-bytes (row)
  (field row "bytes"))

(defun pick-rows (&key job platform language mode)
  "The results of a job on a platform, or only those of one build."
  (remove-if-not (lambda (row)
                   (and (has-value row "job" job)
                        (has-value row "platform" platform)
                        (or (null language) (has-value row "language" language))
                        (or (null mode) (has-value row "mode" mode))))
                 *results*))
