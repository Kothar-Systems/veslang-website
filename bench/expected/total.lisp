;;;; The running total of 32 bits that a benchmark folds its results into, and its inputs.

(defpackage #:ves-website/bench/expected/total
  (:use #:common-lisp)
  (:export #:add-to-total #:keep-32-bits #:step-random))

(in-package #:ves-website/bench/expected/total)

(defun keep-32-bits (number)
  (ldb (byte 32 0) number))

(defun add-to-total (total value)
  (keep-32-bits (+ (* total 31) value)))

(defun step-random (seed)
  "The next number of the generator that fills the inputs."
  (keep-32-bits (+ (* seed 1103515245) 12345)))
