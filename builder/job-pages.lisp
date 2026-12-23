;;;; One page for each benchmark program.

(defpackage #:ves-website/builder/job-pages
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/benchmark-jobs #:*jobs* #:job-about #:job-name #:job-title)
  (:import-from #:ves-website/builder/files #:locate #:read-text #:write-text)
  (:import-from #:ves-website/builder/frame #:frame-page)
  (:import-from #:ves-website/builder/highlight #:highlight #:make-code-box #:make-fold-switch)
  (:import-from #:ves-website/builder/html #:element #:escape-text)
  (:import-from #:ves-website/builder/job-ranks #:describe-place)
  (:import-from #:ves-website/builder/job-tables #:make-job-sizes #:make-job-work)
  (:import-from #:ves-website/builder/job-times #:make-job-times)
  (:import-from #:ves-website/builder/tabs #:make-tab)
  (:import-from #:ves-website/builder/texts #:fill-template)
  (:export #:write-job-pages))

(in-package #:ves-website/builder/job-pages)

(defparameter *page* (read-text (locate "builder/templates/job_page.html")))

;; The label of a tab, the ending of the file and how to color it. The file of version 6 of Ves
;; is called six.ves in every folder.
(defparameter *sources*
  '(("Ves" "ves" "ves") ("C" "c" "c") ("C++" "cpp" "cpp") ("Rust" "rs" "rust")
    ("Ada" "adb" "ada")))

(defparameter *checks*
  `(("sha256" . "OpenSSL gives the same answers.")
    ("aes128" . ,(uiop:strcat "The first block is the test vector of FIPS 197. This AES looks up "
                              "a table by bytes of the key, so its time can give the key away "
                              "through a cache. The one in our library uses no table."))
    ("chacha20" . "The first block is the test vector of RFC 8439.")))

(defparameter *common-check* "A separate version in Common Lisp gives the same answers.")

(defun find-source (job ending)
  (locate "bench/" job "/" (if (string= ending "ves") "six" job) "." ending))

(defun make-source-pane (job ending language)
  (let ((body (highlight (read-text (find-source job ending)) language)))
    (element "div" '(:class "pane")
             (element "figure" '(:class "code")
                      (make-code-box body)
                      (make-fold-switch body)))))

(defun make-source-tabs ()
  (loop for (label) in *sources*
        for number from 1
        append (make-tab "code" number label :is-open (= number 1))))

(defun join-contents (contents)
  (apply #'uiop:strcat contents))

(defun make-job-body (job)
  (let ((name (job-name job)))
    (fill-template *page*
                   (list :job name
                         :title (job-title job)
                         :about (escape-text (job-about job))
                         :tabs (join-contents (make-source-tabs))
                         :panes (join-contents (loop for (nil ending language) in *sources*
                                                     collect (make-source-pane name
                                                                               ending
                                                                               language)))
                         :check (or (cdr (assoc name *checks* :test #'string=)) *common-check*)
                         :place (describe-place name)
                         :times (make-job-times name)
                         :work (make-job-work name)
                         :sizes (make-job-sizes name)))))

(defun write-job-pages ()
  (dolist (job *jobs*)
    (write-text (locate "results/" (job-name job) ".html")
                (frame-page (make-job-body job)
                            :title (format nil "~a, Ves benchmarks" (job-title job))
                            :kind "job"
                            :menu-name "benchmarks"
                            :path-to-root "../"
                            :about (job-about job)
                            :scripts '("race" "copy")))))
