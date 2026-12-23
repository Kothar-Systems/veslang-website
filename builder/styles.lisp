;;;; The stylesheet, joined from one file for each part of the site.

(defpackage #:ves-website/builder/styles
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/files #:locate #:read-text #:write-text)
  (:import-from #:ves-website/builder/texts #:join-lines #:split-words)
  (:export #:write-styles))

(in-package #:ves-website/builder/styles)

;; A later file may change what an earlier one says.
(defparameter *order*
  (split-words
   "fonts base buttons header search hero scenes proofs rooms tables tabs exhibits lists listings
    highlight practice plain split lead works targets figures bars results guide guide_tables
    entries directory shelf cluster foot motion"))

(defun list-style-names ()
  (mapcar #'pathname-name (directory (locate "styles/*.css"))))

(defun check-order ()
  (let ((lost-names (set-exclusive-or *order* (list-style-names) :test #'string=)))
    (when lost-names
      (error "the folder styles and its order differ in ~{~a~^, ~}" lost-names))))

(defun write-styles ()
  (check-order)

  (write-text (locate "web/style.css")
              (join-lines (loop for name in *order*
                                collect (read-text (locate "styles/" name ".css"))))))
