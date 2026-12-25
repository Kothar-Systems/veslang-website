;;;; The pages outside the guide.

(defpackage #:ves-website/builder/pages/pages
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate #:write-text)
  (:import-from #:ves-website/builder/frame/frame #:frame-page)
  (:import-from #:ves-website/builder/html/forms #:render-all)
  (:import-from #:ves-website/builder/pages/parts #:make-part #:read-page)
  (:export #:make-pages #:page-body #:page-name #:page-title #:write-missing-page
           #:write-pages))

(in-package #:ves-website/builder/pages/pages)

(defstruct page
  name title scripts body)

(defparameter *sky* '("motion" "webgl" "stars"))
(defparameter *scenes* '("films" "scenes"))

;; The name, the title and the scripts of each page.
(defparameter *pages*
  `(("index" "Ves, the language for embedded systems"
             ,@*sky* "globe" ,@*scenes* "readings" "renew")
    ("why" "Why Ves" ,@*sky* ,@*scenes* "renew" "copy")
    ("benchmarks" "Benchmarks of Ves" ,@*sky* "race")
    ("ecosystem" "The ecosystem of Ves" ,@*sky* "ecosystem" "copy")
    ("targets" "Targets of Ves" "motion" ,@*scenes*)
    ("sponsor" "Sponsor Ves" ,@*sky* "globe" ,@*scenes*)
    ("beta" "Join the beta of Ves" ,@*sky*)
    ("results" "Every benchmark result of Ves" "results_data" "results")
    ("works" "What works in Ves" ,@*sky* "works")
    ("math" "The math library of Ves" ,@*sky* "race")))

(defun render-page (name)
  (render-all (read-page name) #'make-part))

(defun make-pages ()
  (loop for (name title . scripts) in *pages*
        collect (make-page :name name
                           :title title
                           :scripts scripts
                           :body (render-page name))))

(defun find-menu-name (page)
  (if (string= (page-name page) "results")
      "benchmarks"
      (page-name page)))

(defun write-pages (pages)
  (dolist (page pages)
    (write-text (locate (page-name page) ".html")
                (frame-page (page-body page)
                            :title (page-title page)
                            :kind (page-name page)
                            :menu-name (find-menu-name page)
                            :scripts (page-scripts page)))))

(defun write-missing-page ()
  "GitHub serves this page at any depth, so its links start at the root of the site."
  (write-text (locate "404.html")
              (frame-page (render-page "404")
                          :title "No such page, Ves"
                          :kind "missing"
                          :path-to-root "/veslang-website/")))
