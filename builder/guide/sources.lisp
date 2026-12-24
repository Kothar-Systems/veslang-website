;;;; Where the texts of the guide lie.

(defpackage #:ves-website/builder/guide/sources
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:export #:list-chapter-files #:locate-chapter))

(in-package #:ves-website/builder/guide/sources)

(defun list-chapter-files ()
  (sort (directory (locate "chapters/**/*.md")) #'string< :key #'pathname-name))

(defun locate-chapter (name)
  (or (find name (list-chapter-files) :key #'pathname-name :test #'string=)
      (error "the folder chapters has no ~a.md" name)))
