;;;; The directory of the standard library.

(defpackage #:ves-website/builder/library/directory
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/json #:field #:read-json)
  (:import-from #:ves-website/builder/common/texts
                #:join-texts #:make-slug #:replace-text #:split-words)
  (:import-from #:ves-website/builder/html/html #:element #:mark-code)
  (:import-from #:ves-website/builder/library/functions #:find-call-address)
  (:export #:count-modules #:make-directory))

(in-package #:ves-website/builder/library/directory)

(defparameter *library* (read-json (locate "data/library.json")))
(defparameter *suites* "Suites")

(defun list-module-names (row)
  (split-words (field row "name")))

(defun count-modules ()
  (let ((names (loop for family in (field *library* "there")
                     append (mapcan #'list-module-names (field family "rows")))))
    (format nil "~d" (length names))))

(defun is-suites (family)
  (string= (field family "title") *suites*))

(defun list-present-families ()
  "Pairs of a title and its rows, with the suites first."
  (let ((families (field *library* "there")))
    (loop for family in (append (remove-if-not #'is-suites families)
                                (remove-if #'is-suites families))
          collect (cons (field family "title") (field family "rows")))))

(defun list-coming-families ()
  (flet ((is-planned (row)
           (field row "planned")))
    (let ((rows (field *library* "coming")))
      (list (cons "Being written" (remove-if #'is-planned rows))
            (cons "Planned" (remove-if-not #'is-planned rows))))))

(defun make-link (address code)
  "The code alone where no page has it."
  (if address
      (element "a" (list :href address) code)
      code))

(defun mark-module-name (name)
  "A long name may break after its colons."
  (element "code" nil (replace-text name "::" "::<wbr>")))

(defun link-modules (row)
  "A row names one module or several. They share a link, or each has its own."
  (let ((names (list-module-names row))
        (link (field row "link" "")))
    (if (string= link "")
        (join-texts " " (loop for name in names
                              collect (make-link (find-call-address name)
                                                 (mark-module-name name))))
        (make-link link (join-texts " " (mapcar #'mark-module-name names))))))

(defun link-call (modules call)
  "The link goes to the first of the modules that has an entry for the call."
  (make-link (some (lambda (name) (find-call-address name call)) modules)
             (element "code" nil call)))

(defun make-directory-row (row)
  (let* ((modules (list-module-names row))
         (calls (split-words (field row "functions" "")))
         (links (mapcar (lambda (call) (link-call modules call)) calls)))
    (element "div" nil
             (element "dt" nil (link-modules row))
             (element "dd" nil
                      (mark-code (field row "does"))
                      "."
                      (and links
                           (element "span" '(:class "calls") (join-texts " " links)))))))

(defun make-family (title rows)
  (element "div" (list :class "family" :id (make-slug title))
           (element "h3" nil title)
           (element "dl" nil (mapcar #'make-directory-row rows))))

(defun make-directory ()
  (element "div" '(:class "directory")
           (loop for (title . rows) in (append (list-present-families) (list-coming-families))
                 when rows
                   collect (make-family title rows))))
