;;;; The rows of the search for the modules and calls of the library.

(defpackage #:ves-website/builder/search/call-rows
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/json #:field)
  (:import-from #:ves-website/builder/common/texts #:make-slug)
  (:import-from #:ves-website/builder/library/functions #:find-call-name #:name-module)
  (:import-from #:ves-website/builder/search/row #:make-search-row)
  (:export #:make-call-rows))

(in-package #:ves-website/builder/search/call-rows)

(defparameter *longest-meaning* 200)

(defun cut-meaning (text)
  (subseq text 0 (min (length text) *longest-meaning*)))

(defun make-call-row (module link entry)
  (destructuring-bind (signature words) entry
    (let ((call (find-call-name signature)))
      (make-search-row :kind "call"
                       :page (name-module module)
                       :title (format nil "~a::~a" (field module "name") call)
                       :link (format nil "~a-~a" link (make-slug call))
                       :text (cut-meaning (if (string= words "") signature words))))))

(defun list-single-entries (module)
  "The entries of a module, with the first one of each name."
  (remove-duplicates (field module "entries")
                     :key (lambda (entry) (find-call-name (first entry)))
                     :test #'string=
                     :from-end t))

(defun make-module-rows (book module)
  (let* ((title (name-module module))
         (link (format nil "guide/~a.html#~a" (field book "slug") (make-slug title))))
    (cons (make-search-row :kind "module"
                           :page (field book "title")
                           :title title
                           :link link
                           :text (field module "about"))
          (mapcar (lambda (entry) (make-call-row module link entry))
                  (list-single-entries module)))))

(defun make-call-rows (book)
  (loop for module in (field book "modules")
        append (make-module-rows book module)))
