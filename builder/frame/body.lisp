;;;; The changes that every page gets between its frame.

(defpackage #:ves-website/builder/frame/body
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:all-matches-as-strings #:regex-replace-all)
  (:import-from #:ves-website/builder/common/matches #:find-matches #:found-groups)
  (:import-from #:ves-website/builder/common/texts #:holds #:replace-text)
  (:import-from #:ves-website/builder/html/html #:strip-tags)
  (:export #:prepare-body))

(in-package #:ves-website/builder/frame/body)

(defparameter *folding-table*
  "(?s)<table(?: class=\"figures(?: four| calls)?\")?>.*?</table>")

(defparameter *new-tab* " target=\"_blank\" rel=\"noopener\" ")

(defun keep-code-whole (body)
  "Keeps short code, and an option that starts with two dashes, on one line."
  (let ((short-code (regex-replace-all "<code>([^<]{1,24})</code>"
                                       body
                                       "<code class=\"s\">\\1</code>")))
    (regex-replace-all "(<code>[^<]*?)(--\\w+)" short-code "\\1<span class=\"s\">\\2</span>")))

(defun label-row (row headings)
  (regex-replace-all "<td\\b"
                     row
                     (lambda (cell)
                       (declare (ignore cell))
                       (format nil "<td data-in=\"~a\"" (or (pop headings) "")))
                     :simple-calls t))

(defun list-headings (table)
  (loop for heading in (find-matches "(?s)<th\\b[^>]*>(.*?)</th>" table)
        for text = (strip-tags (first (found-groups heading)))
        collect (replace-text text "\"" "&quot;")))

(defun label-table (table)
  (let ((headings (list-headings table)))
    (regex-replace-all "(?s)<tr\\b.*?</tr>"
                       table
                       (lambda (row) (label-row row headings))
                       :simple-calls t)))

(defun label-cells (body)
  "A narrow window folds these tables, so each cell carries the name of its column."
  (regex-replace-all *folding-table* body #'label-table :simple-calls t))

(defun refuse-missed-links (body)
  (dolist (link (all-matches-as-strings "<a\\b[^>]*href=\"https?://[^>]*>" body))
    (unless (holds "target=\"_blank\"" link)
      (error "this link to another site opens in the same tab: ~a" link))))

(defun open-links-in-tabs (body)
  "Links to other sites get a tab of their own, and links inside this one keep the way back."
  (let ((opened (regex-replace-all "<a\\s+(?=href=\"https?://)"
                                   body
                                   (uiop:strcat "<a" *new-tab*))))
    (refuse-missed-links opened)

    opened))

(defun prepare-body (body)
  (open-links-in-tabs (label-cells (keep-code-whole body))))
