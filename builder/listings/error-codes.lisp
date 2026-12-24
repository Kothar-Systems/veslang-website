;;;; The error codes of the guide.

(defpackage #:ves-website/builder/listings/error-codes
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate #:read-lines)
  (:import-from #:ves-website/builder/common/texts
                #:cut-start #:join-lines #:make-title-case #:split-at-first #:starts-with)
  (:import-from #:ves-website/builder/html/html #:element #:escape-quoted #:mark-code)
  (:export #:explain-error #:list-errors #:make-error-tables))

(in-package #:ves-website/builder/listings/error-codes)

(defparameter *heading* "## ")
(defparameter *lines* (read-lines (locate "data/errors.txt")))

(defun list-errors ()
  "Pairs of a code and what it means."
  (loop for line in *lines*
        unless (starts-with *heading* line)
          collect (multiple-value-call #'cons (split-at-first " " line))))

(defun explain-error (code)
  (or (cdr (assoc code (list-errors) :test #'string=))
      (error "data/errors.txt has no ~a" code)))

(defun make-error-entry (line)
  (multiple-value-bind (code meaning) (split-at-first " " line)
    (element "div" (list :id code)
             (element "dt" nil code)
             (element "dd" nil (mark-code (make-title-case meaning)) "."))))

(defun make-error-heading (line)
  (format nil "<h2>~a</h2>~%<dl class=\"codes\">" (escape-quoted (cut-start *heading* line))))

(defun make-error-tables ()
  "One list under each heading of errors.txt."
  (let ((rows '()))
    (dolist (line *lines*)
      (cond ((not (starts-with *heading* line))
             (push (make-error-entry line) rows))

            (t
             (when rows
               (push "</dl>" rows))

             (push (make-error-heading line) rows))))

    (join-lines (reverse (cons "</dl>" rows)))))
