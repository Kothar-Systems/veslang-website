;;;; What a page tells the browser and the sites that show a link to it.

(defpackage #:ves-website/builder/frame/head
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/html/web-addresses #:stamp-file)
  (:export #:make-head))

(in-package #:ves-website/builder/frame/head)

(defparameter *card* "https://kothar-systems.github.io/veslang-website/web/img/card.jpg")

(defparameter *fonts* '("GeistSerifVF" "IBMPlexMono-Regular" "RobotoVF"))

(defun make-font-link (name path-to-root)
  `(:link :rel "preload" :href ,(format nil "~aweb/fonts/~a.woff2" path-to-root name)
          :as "font" :type "font/woff2" :crossorigin t))

(defun make-head (title about path-to-root)
  `(:head
    (:meta :charset "utf-8")
    (:meta :name "viewport" :content "width=device-width, initial-scale=1")
    (:meta :name "color-scheme" :content "dark")
    (:meta :name "theme-color" :content "#07080a")
    (:meta :name "description" :content ,about)
    (:meta :property "og:title" :content ,title)
    (:meta :property "og:description" :content ,about)
    (:meta :property "og:image" :content ,*card*)
    (:title ,title)
    (:link :rel "icon" :href ,(uiop:strcat path-to-root "web/logo/favicon.svg")
           :type "image/svg+xml")
    ,@(mapcar (lambda (name) (make-font-link name path-to-root)) *fonts*)
    (:link :rel "stylesheet" :href ,(uiop:strcat path-to-root (stamp-file "style.css")))))
