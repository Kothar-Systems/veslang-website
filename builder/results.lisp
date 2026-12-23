;;;; The results of the benchmarks and how to pick from them.

(defpackage #:ves-website/builder/results
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/files #:locate)
  (:import-from #:ves-website/builder/json #:field #:read-json)
  (:import-from #:ves-website/builder/numbers #:format-count)
  (:export #:*results* #:count-bytes #:count-results #:count-work #:has-value #:pick-rows
           #:read-rows))

(in-package #:ves-website/builder/results)

(defun read-rows (name)
  (read-json (locate "bench/" name)))

(defparameter *results* (append (read-rows "results.json") (read-rows "version6.json")))

(defun count-results ()
  (format-count (length *results*)))

(defun count-work (row)
  "Instructions, or clock cycles on the two Arduinos. NIL for a build that nobody counted."
  (or (field row "instructions") (field row "cycles")))

(defun count-bytes (row)
  (field row "bytes"))

(defun has-value (row name value)
  (equal (field row name) value))

(defun pick-rows (&key job platform language mode)
  "The results of a job on a platform, or only those of one build."
  (remove-if-not (lambda (row)
                   (and (has-value row "job" job)
                        (has-value row "platform" platform)
                        (or (null language) (has-value row "language" language))
                        (or (null mode) (has-value row "mode" mode))))
                 *results*))
