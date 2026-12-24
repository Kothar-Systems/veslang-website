;;;; Elements of HTML, and text that is safe between them.

(defpackage #:ves-website/builder/html/html
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all)
  (:import-from #:ves-website/builder/common/texts #:make-slug #:replace-text)
  (:export #:element #:escape-quoted #:escape-text #:make-anchor #:mark-code #:open-tag
           #:strip-tags #:unescape-text))

(in-package #:ves-website/builder/html/html)

(defparameter *named-letters*
  '(("amp" . "&") ("lt" . "<") ("gt" . ">") ("quot" . "\"") ("nbsp" . #.(string (code-char 160)))))

(defun escape-text (text)
  (replace-text (replace-text (replace-text text "&" "&amp;") "<" "&lt;") ">" "&gt;"))

(defun escape-quoted (text)
  "Text for an attribute, where quotes need a name as well."
  (replace-text (replace-text (escape-text text) "\"" "&quot;") "'" "&#x27;"))

(defun read-letter-number (number)
  (let ((is-hexadecimal (char-equal (char number 0) #\x)))
    (string (code-char (if is-hexadecimal
                           (parse-integer number :start 1 :radix 16)
                           (parse-integer number))))))

(defun read-named-letter (name)
  (or (cdr (assoc name *named-letters* :test #'string=))
      (error "no letter has the name ~a here" name)))

(defun unescape-text (text)
  (regex-replace-all "&(?:#(x?[0-9a-fA-F]+)|(\\w+));"
                     text
                     (lambda (whole number name)
                       (declare (ignore whole))
                       (if number
                           (read-letter-number number)
                           (read-named-letter name)))
                     :simple-calls t))

(defun strip-tags (text)
  (regex-replace-all "<.*?>" text ""))

(defun make-anchor (title)
  "The anchor of a heading, from its HTML."
  (make-slug (unescape-text (strip-tags title))))

(defun mark-code (text)
  "Turns `words` into code, and escapes the text."
  (regex-replace-all "`([^`]+)`" (escape-text text) "<code>\\1</code>"))

(defun write-name (name)
  "A name with small letters, such as :|viewBox|, stays as it is."
  (if (some #'lower-case-p (string name))
      (string name)
      (string-downcase name)))

(defun write-attributes (attributes output)
  "Leaves out an attribute whose value is NIL, and writes one that is T with its name alone."
  (loop for (name value) on attributes by #'cddr
        when value
          do (format output " ~a~:[=\"~a\"~;~]" (write-name name) (eq value t) value)))

(defun write-contents (contents output)
  "Contents are texts and lists of contents."
  (dolist (content contents)
    (if (listp content)
        (write-contents content output)
        (write-string content output))))

(defun open-tag (name &rest attributes)
  (with-output-to-string (output)
    (format output "<~a" name)
    (write-attributes attributes output)
    (write-string ">" output)))

(defun element (name attributes &rest contents)
  (with-output-to-string (output)
    (write-string (apply #'open-tag name attributes) output)
    (write-contents contents output)
    (format output "</~a>" name)))
