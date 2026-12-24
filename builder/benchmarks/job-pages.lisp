;;;; One page for each benchmark program.

(defpackage #:ves-website/builder/benchmarks/job-pages
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/benchmarks/job-ranks #:describe-place)
  (:import-from #:ves-website/builder/benchmarks/job-tables #:make-job-sizes #:make-job-work)
  (:import-from #:ves-website/builder/benchmarks/job-times #:make-job-times)
  (:import-from #:ves-website/builder/benchmarks/jobs #:*jobs* #:job-about #:job-name #:job-title)
  (:import-from #:ves-website/builder/code/highlight
                #:highlight #:make-code-box #:make-fold-switch)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text #:write-text)
  (:import-from #:ves-website/builder/common/texts #:join-texts)
  (:import-from #:ves-website/builder/frame/frame #:frame-page)
  (:import-from #:ves-website/builder/html/forms #:render)
  (:import-from #:ves-website/builder/html/html #:element)
  (:import-from #:ves-website/builder/html/tabs #:make-tab)
  (:export #:write-job-pages))

(in-package #:ves-website/builder/benchmarks/job-pages)

;; The label of a tab, the ending of the file and how to color it. The file of today's Ves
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

;; What a reader who knows the job may miss in it.
(defparameter *notes*
  `(("ipv4" . ,(uiop:strcat "A router that only lowers the time to live can correct the checksum "
                            "as RFC 1624 says. All five versions sum the header again."))
    ("cobs" . ,(uiop:strcat "Rust copies each run whole, and the others copy it byte by byte. No "
                            "run is longer than 128 bytes, so none needs the code for 254."))))

(defun find-text (job texts)
  (cdr (assoc job texts :test #'string=)))

(defun find-source (job ending)
  (locate "bench/jobs/" job "/" (if (string= ending "ves") "six" job) "." ending))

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
     ,(format nil "~a~@[ ~a~]"
              (or (find-text job *checks*) *common-check*)
              (find-text job *notes*)))))

(defun make-time-part (job)
  `((:h2 "Time for one round")
    (:p :class "say"
     "A round is the whole job once, as the line at the top says. "
     (:raw ,(describe-place job))
     " Shorter is faster.")
    (:p :class "say"
     "We timed them on one core of a Ryzen 7 8845HS and kept the best of 15 turns, taken in three
      passes.")
    (:raw ,(make-job-times job))))

(defun make-work-part (job)
  `((:h2 "Work for one round")
    (:p :class "say"
     "Instructions for the fastest build in each language, counted one by one. On the two Arduinos
      it's clock cycles, at 16 MHz. Less is better. "
     (:b "Ves")
     " ran as a Linux program with the instruction set of that row. "
     (:b "Ves, old")
     " is our first compiler. An empty place means that we have no number. "
     (:a :href "../benchmarks.html#how" "How we measured"))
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
