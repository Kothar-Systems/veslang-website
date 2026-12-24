;;;; The names of the platforms that the benchmarks ran on.

(defpackage #:ves-website/builder/benchmarks/platforms
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/json #:field #:list-pairs #:read-json)
  (:export #:*instruction-sets* #:*platforms*))

(in-package #:ves-website/builder/benchmarks/platforms)

(defun read-names (list-name)
  "Pairs of a platform and its name."
  (list-pairs (field (read-json (locate "data/platforms.json")) list-name)))

(defparameter *platforms* (read-names "names"))

;; The platform that stands for each instruction set in the results of today's Ves.
(defparameter *instruction-sets* (read-names "instruction_sets"))
