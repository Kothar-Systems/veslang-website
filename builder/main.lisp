;;;; Writes the site from the texts, programs and numbers in this folder.

(defpackage #:ves-website/builder/main
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/benchmarks/job-pages #:write-job-pages)
  (:import-from #:ves-website/builder/benchmarks/results-index #:write-results-index)
  (:import-from #:ves-website/builder/browser/scripts #:write-scripts)
  (:import-from #:ves-website/builder/browser/styles #:write-styles)
  (:import-from #:ves-website/builder/guide/chapters #:read-contents)
  (:import-from #:ves-website/builder/guide/guide #:write-guide)
  (:import-from #:ves-website/builder/pages/pages #:make-pages #:write-missing-page #:write-pages)
  (:import-from #:ves-website/builder/search/index #:write-search)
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
