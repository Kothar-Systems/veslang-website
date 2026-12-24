;;;; The script tags at the end of every page.

(defpackage #:ves-website/builder/frame/script-tags
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/texts #:join-texts)
  (:import-from #:ves-website/builder/html/html #:element)
  (:import-from #:ves-website/builder/html/web-addresses #:stamp-file)
  (:export #:make-script-tags))

(in-package #:ves-website/builder/frame/script-tags)

(defun find-script (name path-to-root)
  (uiop:strcat path-to-root (stamp-file (format nil "scripts/~a.js" name))))

(defun list-index-places (path-to-root)
  "The search loads its rows from here when a reader first comes to the field."
  (list :data-index (find-script "search_data" path-to-root) :data-up path-to-root))

(defun make-script-tag (name path-to-root)
  (let ((places (and (string= name "search_index") (list-index-places path-to-root))))
    (format nil "~a~%"
            (element "script"
                     `(:src ,(find-script name path-to-root) ,@places :defer t)))))

(defun make-script-tags (names path-to-root)
  (join-texts "" (loop for name in (cons "menu" names)
                       collect (make-script-tag name path-to-root))))
