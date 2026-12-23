;;;; One page for each benchmark program.

(defpackage #:ves-website/builder/job-pages
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/benchmark-jobs #:*jobs* #:job-about #:job-name #:job-title)
  (:import-from #:ves-website/builder/files #:locate #:read-text #:write-text)
  (:import-from #:ves-website/builder/forms #:render)
  (:import-from #:ves-website/builder/frame #:frame-page)
  (:import-from #:ves-website/builder/highlight #:highlight #:make-code-box #:make-fold-switch)
  (:import-from #:ves-website/builder/html #:element)
  (:import-from #:ves-website/builder/job-ranks #:describe-place)
  (:import-from #:ves-website/builder/job-tables #:make-job-sizes #:make-job-work)
  (:import-from #:ves-website/builder/job-times #:make-job-times)
  (:import-from #:ves-website/builder/tabs #:make-tab)
  (:import-from #:ves-website/builder/texts #:join-texts)
  (:export #:write-job-pages))

(in-package #:ves-website/builder/job-pages)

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

(defun make-source-panes (job)
  (loop for (nil ending language) in *sources*
        collect (make-source-pane job ending language)))

(defun make-code-part (job)
  `((:h2 "The code")
    (:div :class "tabs five-tabs"
     (:raw ,(join-texts "" (make-source-tabs)))
     (:raw ,(join-texts "" (make-source-panes job))))
    (:p :class "say after"
     ,(or (cdr (assoc job *checks* :test #'string=)) *common-check*))))

(defun make-time-part (job)
  `((:h2 "Time for one round")
    (:p :class "say"
     "A round is the whole job once, as the line at the top says. "
     (:raw ,(describe-place job))
     " Shorter is faster.")
    (:p :class "say"
     "We timed them on one core of a Ryzen 7 8845HS and kept the best of 45 turns, taken in three
      passes.")
    (:raw ,(make-job-times job))))

(defun make-work-part (job)
  `((:h2 "Work for one round")
    (:p :class "say"
     "Instructions for the fastest build in each language, counted one by one. On the two Arduinos
      it's clock cycles, at 16 MHz. Less is better. All of this ran in an emulator. "
     (:b "Ves")
     " ran as a Linux program with the instruction set of that row, and the others ran on a
      simulated board, except on x86-64. "
     (:b "Ves, old")
     " is our first compiler. An empty place means that we have no number.")
    (:raw ,(make-job-work job))))

(defun make-size-part (job)
  `((:h2 "Size")
    (:p :class "say"
     "The smallest build in each language, with the start-up code and the code that prints the
      answer. 1 KB is 1,000 bytes.")
    (:raw ,(make-job-sizes job))
    (:p :class "say after"
     (:a :href ,(uiop:strcat "../results.html?program=" job) "Every build of this program"))))

(defun make-job-body (job)
  (let ((name (job-name job)))
    (render
     `(:main :id "main" :class "wrap plain"
       (:p :class "back" (:a :href "../benchmarks.html" "Benchmarks"))
       (:h1 ,(job-title job))
       (:p :class "about" ,(job-about job))
       ,@(make-code-part name)
       ,@(make-time-part name)
       ,@(make-work-part name)
       ,@(make-size-part name)))))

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
