;;;; The bar at the top of every page, with the menu.

(defpackage #:ves-website/builder/frame/top
  (:use #:common-lisp)
  (:export #:make-top))

(in-package #:ves-website/builder/frame/top)

;; The name of a page, its file and its words in the menu.
(defparameter *menu*
  '(("index" "index.html" "Home") ("why" "why.html" "Why Ves")
    ("benchmarks" "benchmarks.html" "Benchmarks") ("ecosystem" "ecosystem.html" "Ecosystem")
    ("targets" "targets.html" "Targets") ("guide" "guide/index.html" "Guide")
    ("sponsor" "sponsor.html" "Sponsor") ("install" "guide/install.html" "Invite only")))

(defparameter *menu-button*
  '(:button :class "menu-button" :type "button" :popovertarget "menu" :aria-label "Menu"
    (:svg :|viewBox| "0 0 26 18" :width 26 :height 18 :aria-hidden "true"
     (:path :class "closed" :d "M0 1h26M0 9h26M0 17h26")
     (:path :class "opened" :d "M9 1l16 16M25 1L9 17"))))

(defun make-menu (current path-to-root)
  `(:nav :id "menu" :popover t :aria-label "Site"
    ,@(loop for (name file label) in *menu*
            collect `(:a :href ,(uiop:strcat path-to-root file)
                         :aria-current ,(and (equal name current) "page")
                         ,label))))

(defun make-top (current path-to-root)
  "CURRENT is the name of the page that the reader is on, if the menu has it."
  `(:header :class "top"
    (:div :class "wrap"
     (:a :class "brand" :href ,(uiop:strcat path-to-root "index.html")
      (:img :src ,(uiop:strcat path-to-root "web/logo/ves-word.svg")
            :alt "Ves" :width 88 :height 40))
     ,*menu-button*
     ,(make-menu current path-to-root))))
