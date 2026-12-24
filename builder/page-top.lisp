;;;; The bar at the top of every page, with the menu and the search.

(defpackage #:ves-website/builder/page-top
  (:use #:common-lisp)
  (:export #:*lens* #:make-search-box #:make-top))

(in-package #:ves-website/builder/page-top)

;; The name of a page, its file and its words in the menu.
(defparameter *menu*
  '(("index" "index.html" "Home") ("why" "why.html" "Why Ves")
    ("benchmarks" "benchmarks.html" "Benchmarks") ("ecosystem" "ecosystem.html" "Ecosystem")
    ("targets" "targets.html" "Targets") ("guide" "guide/index.html" "Guide")
    ("sponsor" "sponsor.html" "Sponsor")))

(defparameter *hints* '("pattern" "register" "DMA" "GPIO::high" "V0501"))

(defparameter *lens*
  `(:svg :|viewBox| "0 0 18 18" :aria-hidden "true"
    (:path :d ,(uiop:strcat "M12.5 12.5L17 17M7.5 14a6.5 6.5 0 1 1 0-13 "
                            "6.5 6.5 0 0 1 0 13z"))))

(defparameter *menu-button*
  '(:button :class "menu-button" :type "button" :popovertarget "menu" :aria-label "Menu"
    (:svg :|viewBox| "0 0 26 18" :width 26 :height 18 :aria-hidden "true"
     (:path :class "closed" :d "M0 1h26M0 9h26M0 17h26")
     (:path :class "opened" :d "M9 1l16 16M25 1L9 17"))))

(defparameter *search-button*
  `(:button :class "search-button" :type "button" :aria-label "Search the site"
    ,*lens*
    (:span "Search")))

(defun make-menu (current path-to-root)
  `(:nav :id "menu" :popover t :aria-label "Site"
    ,@(loop for (name file label) in *menu*
            collect `(:a :href ,(uiop:strcat path-to-root file)
                         :aria-current ,(and (equal name current) "page")
                         ,label))))

(defun make-top (current path-to-root)
  "CURRENT is the name of the page that the reader is on, if the menu has it. The guide hides the
search button, so it stands left of the links and they keep their places."
  `(:header :class "top"
    (:div :class "wrap"
     (:a :class "brand" :href ,(uiop:strcat path-to-root "index.html")
      (:img :src ,(uiop:strcat path-to-root "web/logo/ves-word.svg")
            :alt "Ves" :width 88 :height 40))
     ,*search-button*
     ,*menu-button*
     ,(make-menu current path-to-root))))

(defun make-search-box ()
  `(:dialog :id "site-search" :aria-label "Search the site"
    (:div :class "asking"
     ,*lens*
     (:input :id "find" :type "search" :placeholder "Search the site" :autocomplete "off"
             :spellcheck "false" :aria-label "Search")
     (:button :class "close" :type "button" "Close"))
    (:div :id "hints"
     "Try "
     ,@(loop for hint in *hints*
             collect `(:button :type "button" ,hint)))
    (:ol :id "found")))
