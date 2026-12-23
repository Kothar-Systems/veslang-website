;;;; The programs of the benchmarks, with what each one does.

(defpackage #:ves-website/builder/benchmark-jobs
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/files #:locate)
  (:import-from #:ves-website/builder/html #:element #:escape-text)
  (:import-from #:ves-website/builder/json #:field #:read-json)
  (:import-from #:ves-website/builder/texts #:join-lines)
  (:export #:*jobs* #:find-job #:job-about #:job-name #:job-title #:link-job #:make-job-list))

(in-package #:ves-website/builder/benchmark-jobs)

(defstruct job
  name title about)

(defun read-jobs ()
  (loop for row in (read-json (locate "data/jobs.json"))
        collect (make-job :name (field row "name")
                          :title (field row "title")
                          :about (field row "about"))))

(defparameter *jobs* (read-jobs))

(defun find-job (name)
  (find name *jobs* :key #'job-name :test #'string=))

(defun link-job (job)
  (element "a" (list :href (format nil "results/~a.html" (job-name job))) (job-title job)))

(defun make-job-row (job)
  (element "tr" nil
           (element "td" nil (link-job job))
           (element "td" nil (escape-text (job-about job)))))

(defun make-job-list ()
  (join-lines (append '("<table class=\"rows two\">")
                      (mapcar #'make-job-row *jobs*)
                      '("</table>"))))
