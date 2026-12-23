;;;; Writes the site from the texts, programs and numbers in this folder.

(defpackage #:ves-website/builder/main
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/chapters #:read-contents)
  (:import-from #:ves-website/builder/guide #:write-guide)
  (:import-from #:ves-website/builder/job-pages #:write-job-pages)
  (:import-from #:ves-website/builder/pages #:make-pages #:write-missing-page #:write-pages)
  (:import-from #:ves-website/builder/results-index #:write-results-index)
  (:import-from #:ves-website/builder/scripts #:write-scripts)
  (:import-from #:ves-website/builder/search #:write-search)
  (:import-from #:ves-website/builder/styles #:write-styles)
  (:export #:main))

(in-package #:ves-website/builder/main)

(defun main (words)
  (declare (ignore words))
  (write-styles)
  (write-scripts)
  (write-results-index)

  (let ((groups (read-contents))
        (pages (make-pages)))
    (write-search groups pages)
    (write-guide groups)
    (write-job-pages)
    (write-pages pages)
    (write-missing-page))

  t)
