;;;; Faults as lists of sentences. An empty list means that all is right.

(defpackage #:ves-website/tests/faults
  (:use #:common-lisp)
  (:export #:compare #:expect))

(in-package #:ves-website/tests/faults)

(defun expect (is-right control &rest words)
  "A list with the sentence when something is wrong."
  (unless is-right
    (list (apply #'format nil control words))))

(defun compare (name found wanted)
  (expect (equalp found wanted) "~a: found ~s, wanted ~s" name found wanted))
