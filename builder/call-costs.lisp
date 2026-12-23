;;;; What a call of the library costs at most on an STM32F405 at its first clock.

(defpackage #:ves-website/builder/call-costs
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/figures
                #:add-unit #:make-figure-cell #:make-figure-table)
  (:import-from #:ves-website/builder/html #:element)
  (:import-from #:ves-website/builder/json #:field)
  (:import-from #:ves-website/builder/numbers #:format-count #:format-fixed)
  (:import-from #:ves-website/builder/results #:read-rows)
  (:export #:make-cost-table))

(in-package #:ves-website/builder/call-costs)

(defparameter *megahertz* 16)

(defun format-duration (cycles)
  (let* ((microseconds (/ cycles *megahertz*))
         (is-long (>= microseconds 10000))
         (duration (if is-long (/ microseconds 1000) microseconds)))
    (add-unit (if (< duration 100)
                  (format-fixed duration 1)
                  (format-count (round duration)))
              (if is-long "ms" "µs"))))

(defun make-cost-row (row)
  (let ((cycles (field row "cycles")))
    (element "tr" nil
             (element "td" nil (element "code" nil (field row "call")))
             (element "td" nil (field row "about"))
             (make-figure-cell (add-unit (format-count cycles) "cycles"))
             (make-figure-cell (format-duration cycles))
             (make-figure-cell (add-unit (field row "stack") "bytes")))))

(defun make-cost-table ()
  (make-figure-table '("Call" "What it does")
                     '("Cycles" "At 16 MHz" "Stack")
                     (mapcar #'make-cost-row (read-rows "library_cost.json"))
                     "figures calls"))
