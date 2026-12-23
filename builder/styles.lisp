;;;; Turns the LASS in styles/, one file for each part of the site, into the stylesheet.

(defpackage #:ves-website/builder/styles
  (:use #:common-lisp)
  (:import-from #:lass #:compile-sheet #:write-sheet)
  (:import-from #:ves-website/builder/files #:locate #:write-text)
  (:import-from #:ves-website/builder/texts #:split-words #:starts-with)
  (:export #:write-styles))

(in-package #:ves-website/builder/styles)

;; A later file may change what an earlier one says.
(defparameter *order*
  (split-words
   "fonts base buttons header search hero scenes proofs rooms tables tabs exhibits lists listings
    highlight practice plain split lead works targets figures bars results guide guide-tables
    entries directory shelf cluster foot motion"))

;; LASS adds these for old browsers. Safari still needs the one of user-select.
(defparameter *old-prefixes*
  '("-moz-" "-o-" "-ms-" "-webkit-trans" "-webkit-filter" "-webkit-box-shadow"))

(defun list-style-names ()
  (mapcar #'pathname-name (directory (locate "styles/*.lass"))))

(defun check-order ()
  (let ((lost-names (set-exclusive-or *order* (list-style-names) :test #'string=)))
    (when lost-names
      (error "the folder styles and its order differ in ~{~a~^, ~}" lost-names))))

(defun read-style (name)
  (let ((*package* (find-package '#:ves-website/builder/styles)))
    (uiop:read-file-forms (locate "styles/" name ".lass") :external-format :utf-8)))

(defun is-old-property (item)
  (and (consp item)
       (eq (first item) :property)
       (some (lambda (prefix) (starts-with prefix (second item))) *old-prefixes*)))

(defun drop-old-properties (item)
  (if (consp item)
      (mapcar #'drop-old-properties (remove-if #'is-old-property item))
      item))

(defun write-styles ()
  (check-order)

  (let ((sheet (apply #'compile-sheet (mapcan #'read-style *order*))))
    (write-text (locate "web/style.css")
                (format nil "~a~%" (write-sheet (drop-old-properties sheet) :pretty t)))))
