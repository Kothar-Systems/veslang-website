;;;; The rows of the search for each keyword, operator, claim and command.

(defpackage #:ves-website/builder/search/word-rows
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/matches #:find-matches #:found-groups)
  (:import-from #:ves-website/builder/common/texts #:join-texts #:split-words #:starts-with)
  (:import-from #:ves-website/builder/guide/chapter #:chapter-name #:chapter-title)
  (:import-from #:ves-website/builder/html/html #:strip-tags #:unescape-text)
  (:import-from #:ves-website/builder/search/row #:make-search-row)
  (:export #:has-words #:make-word-rows))

(in-package #:ves-website/builder/search/word-rows)

(defparameter *chapters* '("keywords" "operators" "claims" "commands"))

(defun has-words (chapter)
  "Whether the tables of the chapter begin with words of the language or of the tool."
  (member (chapter-name chapter) *chapters* :test #'string=))

(defun list-groups (pattern html)
  "The first group of each match."
  (loop for match in (find-matches pattern html)
        collect (first (found-groups match))))

(defun read-text (html)
  (join-texts " " (split-words (unescape-text (strip-tags html)))))

(defun make-table-rows (chapter anchor words meaning)
  "One row for each word in the cell of words."
  (loop for word in (list-groups "(?s)<code[^>]*>(.*?)</code>" words)
        collect (make-search-row :kind "word"
                                 :page (chapter-title chapter)
                                 :title (read-text word)
                                 :link (format nil "guide/~a.html#~a"
                                               (chapter-name chapter)
                                               anchor)
                                 :text (read-text meaning))))

(defun make-word-rows (chapter anchor body)
  "The words in the tables of one section. Some tables name the place first and the words second."
  (loop for row in (list-groups "(?s)<tr>(.*?)</tr>" body)
        for (first-cell second-cell) = (list-groups "(?s)<td[^>]*>(.*?)</td>" row)
        append (cond ((not second-cell) '())
                     ((starts-with "<code" first-cell)
                      (make-table-rows chapter anchor first-cell second-cell))
                     ((starts-with "<code" second-cell)
                      (make-table-rows chapter anchor second-cell first-cell)))))
