;;;; The Ves listings that stand between the text of the guide.

(defpackage #:ves-website/tools/guide-listings
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/files #:locate #:read-text)
  (:import-from #:ves-website/builder/listings #:read-option)
  (:import-from #:ves-website/builder/matches #:find-matches #:found-groups)
  (:import-from #:ves-website/builder/texts
                #:read-options #:split-at-first #:split-words #:trim-line-ends)
  (:export #:find-chapters #:has-word #:is-empty #:listing-name #:listing-options
           #:listing-source #:make-listing #:read-listings #:read-stop))

(in-package #:ves-website/tools/guide-listings)

;; NAME is the file that holds the listing. OPTIONS are the words behind the name of the language.
(defstruct listing
  name options source)

(defun find-chapters ()
  (sort (directory (locate "guide/*.md")) #'string< :key #'pathname-name))

(defun read-listings (chapter-path)
  "A listing that names a file has no source."
  (loop for fence in (find-matches "(?sm)^```ves([^\\n]*)\\n(.*?)^```$" (read-text chapter-path))
        for (options source) = (found-groups fence)
        collect (make-listing :name (file-namestring chapter-path)
                              :options options
                              :source (trim-line-ends source))))

(defun is-empty (listing)
  (null (split-words (listing-source listing))))

(defun has-word (listing word)
  (and (member word (split-words (listing-options listing)) :test #'string=) t))

(defun read-stop (listing)
  "The error code and the line that a listing says it stops with, as a pair."
  (let ((stop (read-option "stop" (read-options (listing-options listing)))))
    (when stop
      (multiple-value-bind (code line) (split-at-first ":" stop)
        (cons code (parse-integer line))))))
