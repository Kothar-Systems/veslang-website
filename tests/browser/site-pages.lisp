;;;; The names of the built pages that the tests open.

(defpackage #:ves-website/tests/browser/site-pages
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:export #:*all-pages* #:*main-pages* #:*result-pages*))

(in-package #:ves-website/tests/browser/site-pages)

(defun list-folder (folder)
  (loop for path in (directory (locate folder "*.html"))
        collect (uiop:strcat folder (file-namestring path))))

;; The links of 404.html start at the root of GitHub Pages, so it has no styles here.
(defparameter *main-pages* (remove "404.html" (list-folder "") :test #'string=))
(defparameter *result-pages* (list-folder "results/"))
(defparameter *all-pages* (append *main-pages* (list-folder "guide/") *result-pages*))
