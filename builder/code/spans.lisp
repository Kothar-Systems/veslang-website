;;;; The elements that give each token of a listing its color.

(defpackage #:ves-website/builder/code/spans
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/html/html #:element #:escape-text)
  (:export #:make-span))

(in-package #:ves-website/builder/code/spans)

(defun make-span (css-class text)
  "Text without a class gets no element."
  (if css-class
      (element "span" (list :class css-class) (escape-text text))
      (escape-text text)))
