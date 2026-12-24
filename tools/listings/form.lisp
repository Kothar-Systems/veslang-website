;;;; The rules for the form of a listing, checked line by line.

(defpackage #:ves-website/tools/listings/form
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:all-matches-as-strings #:register-groups-bind #:scan)
  (:import-from #:ves-website/builder/code/tokens #:token-kind #:token-text)
  (:import-from #:ves-website/builder/code/ves-tokens #:*keywords* #:is-one-of #:split-ves)
  (:import-from #:ves-website/builder/common/texts #:ends-with #:holds #:split-lines)
  (:import-from #:ves-website/builder/listings/error-codes #:list-errors)
  (:import-from #:ves-website/tools/listings/guide-listings #:listing-source #:read-stop)
  (:export #:find-form-faults #:is-error-code))

(in-package #:ves-website/tools/listings/form)

(defparameter *brackets* '((")" . "(") ("]" . "[") ("}" . "{")))
(defparameter *most-columns* 100)

(defun is-error-code (code)
  (and (assoc code (list-errors) :test #'string=) t))

(defun trim-spaces (line)
  (string-trim '(#\Space #\Tab) line))

(defun mark-doc-lines (lines)
  "Whether each line belongs to a text in triple quotes."
  (let ((is-doc nil))
    (loop for line in lines
          for is-inside = is-doc
          for is-opening = (and (not is-doc) (ends-with "\"\"\"" (trim-spaces line)))
          do (setf is-doc (if is-inside
                              (string/= (trim-spaces line) "\"\"\"")
                              is-opening))
          collect (or is-inside is-opening))))

(defun find-token-faults (line open-brackets)
  "Gives the faults, and the brackets that are open behind the line as a second value."
  (let ((faults '()))
    (dolist (token (split-ves line))
      (let* ((text (token-text token))
             (partner (cdr (assoc text *brackets* :test #'string=))))
        (cond ((eq (token-kind token) :bad)
               (push (format nil "holds ~a" text) faults))

              ((not (eq (token-kind token) :operator)))

              ((is-one-of '("(" "[" "{") text)
               (push text open-brackets))

              ((and partner (not (equal (pop open-brackets) partner)))
               (push (format nil "closes ~a out of order" text) faults)))))

    (values (nreverse faults) open-brackets)))

(defun find-word-faults (line)
  (append (unless (holds "\"" line)
            (loop for word in (all-matches-as-strings
                               "\\b(?:let|fn|while|else|struct|enum|null|return)\\b" line)
                  collect (format nil "uses ~a" word)))
          (when (scan "^\\s*if\\b" line)
            '("starts with if"))
          (when (scan ";\\s*$" line)
            '("ends with a semicolon"))))

(defun find-indent-faults (line)
  (let ((indent (or (position-if-not (lambda (letter) (find letter '(#\Space #\Tab))) line)
                    (length line))))
    (unless (zerop (mod indent 4))
      (list (format nil "is indented by ~d" indent)))))

(defun find-name-faults (line)
  (append (when (scan "^\\s*(?:type|reactor|module) [a-z0-9_]" line)
            '("names a type in small letters"))
          (register-groups-bind (name) ("^\\s*(\\w+): " line)
            (when (and (is-one-of *keywords* name)
                       (not (is-one-of '("input" "output") name)))
              (list (format nil "uses the keyword ~a as a name" name))))))

(defun find-stop-faults (listing line-count)
  (let ((stop (read-stop listing)))
    (when stop
      (append (unless (is-error-code (car stop))
                (list (format nil "~a is not in errors.txt" (car stop))))
              (when (> (cdr stop) line-count)
                (list (format nil "stops on line ~d of ~d" (cdr stop) line-count)))))))

(defun find-length-faults (line)
  (when (> (length line) *most-columns*)
    (list (format nil "has ~d columns" (length line)))))

(defun find-line-faults (lines)
  "Gives the faults of all lines, and the brackets that stay open as a second value."
  (let ((open-brackets '())
        (faults '()))
    (loop for line in lines
          for is-doc in (mark-doc-lines lines)
          for number from 1
          for line-faults = (find-length-faults line)
          do (unless is-doc
               (multiple-value-bind (token-faults brackets) (find-token-faults line open-brackets)
                 (setf open-brackets brackets
                       line-faults (append line-faults
                                           token-faults
                                           (find-word-faults line)
                                           (find-indent-faults line)
                                           (find-name-faults line)))))

             (dolist (fault line-faults)
               (push (format nil "line ~d ~a" number fault) faults)))

    (values (nreverse faults) open-brackets)))

(defun find-form-faults (listing)
  (let ((lines (split-lines (listing-source listing))))
    (multiple-value-bind (faults open-brackets) (find-line-faults lines)
      (append faults
              (when open-brackets
                (list (format nil "leaves ~{~a~} open" (reverse open-brackets))))
              (find-stop-faults listing (length lines))))))
