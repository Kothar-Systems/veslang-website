;;;; Numbers as text, with the last digit rounded from the exact value.

(defpackage #:ves-website/builder/common/numbers
  (:use #:common-lisp)
  (:export #:divide #:find-geometric-mean #:format-count #:format-fixed))

(in-package #:ves-website/builder/common/numbers)

(defun divide (dividend divisor)
  (/ (float dividend 1d0) (float divisor 1d0)))

(defun find-geometric-mean (ratios)
  (exp (/ (reduce #'+ (mapcar #'log ratios)) (length ratios))))

(defun format-count (count)
  "A whole number with a comma between each three digits."
  (format nil "~:d" count))

(defun format-fixed (number digits)
  "A number from 0 up with this many digits behind the point. FORMAT rounds some of them wrong."
  (let ((scale (expt 10 digits)))
    (multiple-value-bind (whole part) (floor (round (* (rational number) scale)) scale)
      (if (zerop digits)
          (format nil "~d" whole)
          (format nil "~d.~v,'0d" whole digits part)))))
