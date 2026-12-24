;;;; The version of Ves that the pages name.

(defpackage #:ves-website/builder/version
  (:use #:common-lisp)
  (:export #:*version* #:name-version))

(in-package #:ves-website/builder/version)

(defparameter *version* "0.5")

(defun name-version ()
  (uiop:strcat "Ves " *version*))
