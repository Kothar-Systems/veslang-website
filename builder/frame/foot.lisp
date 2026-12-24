;;;; The foot of every page, with links to all parts of the site.

(defpackage #:ves-website/builder/frame/foot
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:scan)
  (:export #:make-foot))

(in-package #:ves-website/builder/frame/foot)

(defparameter *maker* "https://github.com/Kothar-Systems")
(defparameter *issues* "https://github.com/Kothar-Systems/veslang-website/issues")

;; The label of a list, its title, and the address and the words of each link.
(defparameter *lists*
  `(("Ves" "Ves"
     ("index.html" "Home") ("why.html" "Why Ves") ("sponsor.html" "Sponsor")
     (,*issues* "Contact"))
    ("Technical" "Technical"
     ("benchmarks.html" "Benchmarks") ("ecosystem.html" "Ecosystem") ("targets.html" "Targets")
     ("works.html" "What works") ("math.html" "Math results"))
    ("Developers" "Developers"
     ("guide/install.html" "Install") ("guide/index.html" "Guide")
     ("guide/start.html" "The first ten minutes")
     ("guide/best.html" "Best features") ("guide/library.html" "Standard library")
     ("guide/errors.html" "Error codes"))))

(defun make-link (address words path-to-root)
  "A link to another site opens in a tab of its own."
  (if (scan "^https:" address)
      `(:a :href ,address :target "_blank" :rel "noopener" ,words)
      `(:a :href ,(uiop:strcat path-to-root address) ,words)))

(defun make-link-list (label title links path-to-root)
  `(:nav :aria-label ,label
    (:p ,title)
    ,@(loop for (address words) in links
            collect (make-link address words path-to-root))))

(defun make-foot (path-to-root has-stars)
  `(:footer :class "foot"
    (:div :class "wrap"
     (:div
      (:img :src ,(uiop:strcat path-to-root "web/logo/ves-seal.svg")
            :alt "" :width 150 :height 150)
      (:p "Ves is made by " ,(make-link *maker* "Kothar Systems" path-to-root)
       ". It's "
       ,(make-link "guide/install.html" "invite only" path-to-root)
       ", and an invited GitHub account can read its source.")
      ,(and has-stars
            '(:p :class "source" "Stars: Yale Bright Star Catalogue")))
     ,@(loop for (label title . links) in *lists*
             collect (make-link-list label title links path-to-root)))))
