;;;; The rows of the search for every page of the site.

(defpackage #:ves-website/builder/search/page-rows
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all #:register-groups-bind)
  (:import-from #:ves-website/builder/benchmarks/jobs #:*jobs* #:job-about #:job-name #:job-title)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/json #:field #:list-keys #:read-json)
  (:import-from #:ves-website/builder/common/matches
                #:find-matches #:found-groups #:split-at-matches)
  (:import-from #:ves-website/builder/common/texts #:join-texts #:split-words)
  (:import-from #:ves-website/builder/guide/chapter
                #:chapter-about #:chapter-body #:chapter-name #:chapter-search-rows
                #:chapter-sections #:chapter-title)
  (:import-from #:ves-website/builder/html/html #:unescape-text)
  (:import-from #:ves-website/builder/listings/error-codes #:list-errors)
  (:import-from #:ves-website/builder/search/row #:make-search-row)
  (:import-from #:ves-website/builder/search/word-rows #:has-words #:make-word-rows)
  (:export #:list-word-links #:make-chapter-rows #:make-error-rows #:make-job-rows
           #:make-page-rows))

(in-package #:ves-website/builder/search/page-rows)

;; Links from guide/ with the words that readers of other languages may type.
(defparameter *search-words* (read-json (locate "data/search_words.json")))
(defparameter *longest-text* 4000)

(defun list-word-links ()
  (list-keys *search-words*))

(defun find-other-words (link)
  (field *search-words* link ""))

(defun read-plain-text (body)
  "The words between the tags, without those of scripts and drawings."
  (let* ((quiet-body (regex-replace-all "(?s)<(script|svg|canvas|video)\\b.*?</\\1>" body " "))
         (text (unescape-text (regex-replace-all "<[^>]+>" quiet-body " "))))
    (join-texts " " (split-words text))))

(defun cut-plain-text (body)
  (let ((text (read-plain-text body)))
    (subseq text 0 (min (length text) *longest-text*))))

(defun make-section-row (chapter anchor body)
  (let* ((address (format nil "~a.html#~a" (chapter-name chapter) anchor))
         (title (cdr (assoc anchor (chapter-sections chapter) :test #'string=))))
    (make-search-row :kind (if (string= (chapter-name chapter) "grammar") "rule" "section")
                     :page (chapter-title chapter)
                     :title (unescape-text title)
                     :link (uiop:strcat "guide/" address)
                     :text (read-plain-text body)
                     :other-words (find-other-words address))))

(defun make-chapter-row (chapter opening)
  (let ((page (uiop:strcat (chapter-name chapter) ".html")))
    (make-search-row :kind "page"
                     :page "Guide"
                     :title (chapter-title chapter)
                     :link (uiop:strcat "guide/" page)
                     :text (read-plain-text (format nil "~a ~a" (chapter-about chapter) opening))
                     :other-words (find-other-words page))))

(defun make-text-rows (chapter)
  "One row for the opening of a chapter and one for each of its sections."
  (multiple-value-bind (bodies headings)
      (split-at-matches "<h2 id=\"([^\"]+)\">.*?</h2>" (chapter-body chapter))
    (cons (make-chapter-row chapter (first bodies))
          (loop for heading in headings
                for body in (rest bodies)
                for (anchor) = (found-groups heading)
                collect (make-section-row chapter anchor body)
                when (has-words chapter)
                  append (make-word-rows chapter anchor body)))))

(defun make-chapter-rows (chapter)
  (or (chapter-search-rows chapter)
      (make-text-rows chapter)))

(defun find-anchor (attributes body-before)
  "The anchor of a heading, or of the last section or fold that opens before it."
  (or (register-groups-bind (own-anchor) ("id=\"([^\"]+)\"" attributes)
        own-anchor)
      (let ((outer (find-matches "<(?:section|details)\\b[^>]*\\bid=\"([^\"]+)\"" body-before)))
        (first (and outer (found-groups (first (last outer))))))))

(defun make-heading-row (page title body-before heading section-body)
  (destructuring-bind (attributes words) (found-groups heading)
    (let* ((anchor (find-anchor attributes body-before))
           (link (format nil "~a~@[#~a~]" page anchor)))
      (make-search-row :kind "section"
                       :page title
                       :title (read-plain-text words)
                       :link link
                       :text (cut-plain-text section-body)
                       :other-words (find-other-words (uiop:strcat "../" link))))))

(defun name-place (name title)
  "What an answer says of its page."
  (if (string= name "index") "Front page" title))

(defun make-page-rows (name title body)
  "One row for the opening of a page outside the guide and one for each of its headings."
  (multiple-value-bind (bodies headings) (split-at-matches "(?s)<h2([^>]*)>(.*?)</h2>" body)
    (let ((page (uiop:strcat name ".html")))
      (cons (make-search-row :kind "page"
                             :page "Ves"
                             :title title
                             :link page
                             :text (cut-plain-text (first bodies))
                             :other-words (find-other-words (uiop:strcat "../" page)))
            (loop for body-before in bodies
                  for heading in headings
                  for section-body in (rest bodies)
                  collect (make-heading-row page
                                            (name-place name title)
                                            body-before
                                            heading
                                            section-body))))))

(defun make-job-rows ()
  (loop for job in *jobs*
        collect (make-search-row :kind "section"
                                 :page "Benchmarks"
                                 :title (job-title job)
                                 :link (format nil "results/~a.html" (job-name job))
                                 :text (job-about job))))

(defun make-error-rows ()
  (loop for (code . meaning) in (list-errors)
        collect (make-search-row :kind "error"
                                 :page "Error codes"
                                 :title code
                                 :link (uiop:strcat "guide/errors.html#" code)
                                 :text (remove #\` meaning))))
