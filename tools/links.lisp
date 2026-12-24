;;;; Checks that each link and picture of the built pages leads to something.

(defpackage #:ves-website/tools/links
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:scan)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text)
  (:import-from #:ves-website/builder/common/json #:field #:list-pairs)
  (:import-from #:ves-website/builder/common/matches #:find-matches #:found-groups)
  (:import-from #:ves-website/builder/common/texts #:split-at-first)
  (:export #:main))

(in-package #:ves-website/tools/links)

(defparameter *address*
  "(?:href|src|poster|data-(?:src|big|small|wide|tall|index))=\"([^\"]+)\"")

(defun list-page-paths ()
  "All pages but 404.html, whose links hold for the live address."
  (remove "404"
          (append (directory (locate "*.html"))
                  (directory (locate "guide/*.html"))
                  (directory (locate "results/*.html")))
          :key #'pathname-name
          :test #'string=))

(defun read-pages ()
  "The text of each page by its path."
  (let ((pages (make-hash-table :test #'equal)))
    (dolist (path (list-page-paths))
      (setf (gethash (namestring path) pages) (read-text path)))

    pages))

(defun list-values-of (pattern text)
  (loop for match in (find-matches pattern text)
        collect (first (found-groups match))))

(defun index-anchors (pages)
  "The anchors of each page, as pairs of a path and an anchor."
  (let ((anchors (make-hash-table :test #'equal)))
    (loop for (path . text) in (list-pairs pages)
          do (dolist (anchor (list-values-of "\\bid=\"([^\"]+)\"" text))
               (setf (gethash (cons path anchor) anchors) t)))

    anchors))

(defun find-target (page-path address)
  "The file that an address leads to, and the place in it as a second value."
  (multiple-value-bind (file place) (split-at-first "#" address)
    (let ((name (split-at-first "?" file)))
      (values (if (string= name "")
                  page-path
                  (uiop:native-namestring
                   (uiop:merge-pathnames* (uiop:parse-native-namestring name) page-path)))
              place))))

(defun is-dead (page-path address pages anchors)
  (multiple-value-bind (target place) (find-target page-path address)
    (let ((true-target (probe-file (uiop:parse-native-namestring target))))
      (or (null true-target)
          (and (string/= place "")
               (field pages (namestring true-target))
               (not (gethash (cons (namestring true-target) place) anchors)))))))

(defun list-inner-addresses (pages)
  "Pairs of the path of a page and an address on it."
  (loop for (path . text) in (list-pairs pages)
        append (loop for address in (list-values-of *address* text)
                     unless (scan "^(?:https?:|mailto:|data:)" address)
                       collect (cons path address))))

(defun main (words)
  (declare (ignore words))
  (let* ((pages (read-pages))
         (anchors (index-anchors pages))
         (addresses (list-inner-addresses pages))
         (dead-links (loop for (path . address) in addresses
                           when (is-dead path address pages anchors)
                             collect (format nil "~a: ~a" (enough-namestring path (locate))
                                             address))))
    (format t "~{~a~%~}~d links, ~d dead~%" dead-links (length addresses) (length dead-links))

    (null dead-links)))
