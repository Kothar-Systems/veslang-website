;;;; The chapters of the guide with every call of the library.

(defpackage #:ves-website/builder/call-chapters
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/call-rows #:make-call-rows)
  (:import-from #:ves-website/builder/chapter #:make-chapter)
  (:import-from #:ves-website/builder/functions #:*books* #:find-call-name #:name-module)
  (:import-from #:ves-website/builder/highlight #:highlight)
  (:import-from #:ves-website/builder/html #:element #:mark-code)
  (:import-from #:ves-website/builder/json #:field)
  (:import-from #:ves-website/builder/texts #:join-texts #:make-slug #:replace-text)
  (:export #:make-call-chapters))

(in-package #:ves-website/builder/call-chapters)

(defun make-entry (signature words anchor)
  (element "div" (list :id anchor)
           (element "dt" nil (element "code" nil (highlight signature "ves")))
           (and (string/= words "")
                (element "dd" nil (mark-code words)))))

(defun make-entries (module)
  "Calls of one name share an anchor, which only the first of them carries."
  (let ((used-anchors '()))
    (loop for (signature words) in (field module "entries")
          for anchor = (make-slug (format nil "~a-~a"
                                          (name-module module)
                                          (find-call-name signature)))
          for is-used = (member anchor used-anchors :test #'string=)
          collect (make-entry signature words (if is-used nil anchor))
          do (push anchor used-anchors))))

(defun make-module (module)
  (let* ((title (name-module module))
         (anchor (make-slug title)))
    (uiop:strcat (element "h2" (list :id anchor)
                          (element "a" (list :href (uiop:strcat "#" anchor))
                                   (replace-text title "::" "::<wbr>")))
                 (element "p" nil (mark-code (field module "about")))
                 (element "dl" '(:class "entries") (make-entries module)))))

(defun make-call-chapter (book)
  (let ((modules (field book "modules")))
    (make-chapter :name (field book "slug")
                  :title (field book "title")
                  :about (format nil "~a Each entry shows how to call it." (field book "about"))
                  :body (join-texts "" (mapcar #'make-module modules))
                  :sections (loop for module in modules
                                  for title = (name-module module)
                                  collect (cons (make-slug title) title))
                  :search-rows (make-call-rows book))))

(defun make-call-chapters ()
  (mapcar #'make-call-chapter *books*))
