;;;; The script tags at the end of every page.

(defpackage #:ves-website/builder/script-tags
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/html #:element)
  (:import-from #:ves-website/builder/texts #:join-texts)
  (:import-from #:ves-website/builder/web-addresses #:stamp-file)
  (:export #:make-script-tags))

(in-package #:ves-website/builder/script-tags)

(defun find-script (name path-to-root)
  (uiop:strcat path-to-root (stamp-file (format nil "scripts/~a.js" name))))

(defun make-script-tag (name path-to-root)
  (format nil "~a~%" (element "script" (list :src (find-script name path-to-root) :defer t))))

(defun make-search-index-tag (path-to-root)
  "The script loads the rows of the index only when a reader comes to a field."
  (format nil "~a~%"
          (element "script"
                   (list :src (find-script "search_index" path-to-root)
                         :data-index (find-script "search_data" path-to-root)
                         :data-up path-to-root
                         :defer t))))

(defun make-script-tags (names path-to-root)
  (flet ((make-tag (name)
           (make-script-tag name path-to-root)))
    (join-texts "" (append (list (make-tag "menu") (make-search-index-tag path-to-root))
                           (mapcar #'make-tag '("search_list" "search_box"))
                           (mapcar #'make-tag names)))))
