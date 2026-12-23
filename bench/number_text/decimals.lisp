;;;; Reads decimal texts as the bits of the nearest float, with exact numbers on the way.

(defpackage #:ves-website/bench/number_text/decimals
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:register-groups-bind)
  (:export #:*double* #:*single* #:read-float-bits))

(in-package #:ves-website/bench/number_text/decimals)

;; The bits of the digits and the lowest power of two that a format can hold.
(defstruct (float-format (:constructor make-float-format (digit-bits lowest-power)))
  digit-bits lowest-power)

(defparameter *single* (make-float-format 23 -149))
(defparameter *double* (make-float-format 52 -1074))

(defun read-decimal (text)
  "A text such as 1.25e-7 as an exact number. It takes no sign in front."
  (register-groups-bind (whole part power)
      ("^(\\d+)(?:\\.(\\d+))?(?:[eE]([+-]?\\d+))?$" text)
    (let ((digits (parse-integer (uiop:strcat whole (or part ""))))
          (shift (- (parse-integer (or power "0")) (length part))))
      (* digits (expt 10 shift)))))

(defun find-power (number float-format)
  "The power of two of the last digit, so that the digits fill the format or it ends."
  (let ((guess (- (integer-length (numerator number))
                  (integer-length (denominator number))
                  (float-format-digit-bits float-format)
                  1)))
    (loop for power from guess
          when (< (/ number (expt 2 power)) (expt 2 (1+ (float-format-digit-bits float-format))))
            return (max power (float-format-lowest-power float-format)))))

(defun read-float-bits (text float-format)
  "ROUND takes the even one of two floats that lie equally near, as the standard asks."
  (let ((number (read-decimal text)))
    (if (zerop number)
        0
        (let* ((power (find-power number float-format))
               (digits (round (/ number (expt 2 power))))
               (steps (- power (float-format-lowest-power float-format))))
          (+ (ash steps (float-format-digit-bits float-format)) digits)))))
