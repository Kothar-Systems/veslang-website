;;;; The index of the search, which covers every page of the site.

(defpackage #:ves-website/builder/search/index
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate #:write-text)
  (:import-from #:ves-website/builder/common/json #:quote-json)
  (:import-from #:ves-website/builder/common/texts #:cut-start #:starts-with)
  (:import-from #:ves-website/builder/guide/guide #:list-chapters)
  (:import-from #:ves-website/builder/pages/pages #:page-body #:page-name #:page-title)
  (:import-from #:ves-website/builder/search/page-rows
                #:list-word-links #:make-chapter-rows #:make-error-rows #:make-job-rows
                #:make-page-rows)
  (:import-from #:ves-website/builder/search/row #:list-row-fields #:search-row-link)
  (:export #:write-search))

(in-package #:ves-website/builder/search/index)

(defparameter *opening*
  "/* Written by site.lisp. A row holds kind, page, title, link, text and other words for it. */
window.VES_INDEX = [")

(defun find-row-link (link)
  "A link from guide/ as a link from the folder above it."
  (if (starts-with "../" link)
      (cut-start "../" link)
      (uiop:strcat "guide/" link)))

(defun check-search-words (rows)
  "Stops the build where search_words.json has a link that no row has."
  (let* ((links (mapcar #'search-row-link rows))
         (lost-links (remove-if (lambda (link)
                                  (member (find-row-link link) links :test #'string=))
                                (list-word-links))))
    (when lost-links
      (error "data/search_words.json names no section: ~{~a~^, ~}" lost-links))))

(defun write-row (row)
  (format nil "[~{~a~^, ~}]" (mapcar #'quote-json (list-row-fields row))))

(defun list-text-rows (groups pages)
  (append (mapcan (lambda (chapter) (copy-list (make-chapter-rows chapter)))
                  (list-chapters groups))
          (loop for page in pages
                append (make-page-rows (page-name page) (page-title page) (page-body page)))))

(defun write-search (groups pages)
  "Takes the groups of the guide and all other pages."
  (let ((rows (list-text-rows groups pages)))
    (check-search-words rows)

    (write-text (locate "web/scripts/search_data.js")
                (format nil "~a~%~{~a~^,~%~}~%];~%"
                        *opening*
                        (mapcar #'write-row
                                (append rows (make-job-rows) (make-error-rows)))))))
