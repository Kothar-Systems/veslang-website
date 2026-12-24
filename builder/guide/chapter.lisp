;;;; What the site knows of one chapter of the guide.

(defpackage #:ves-website/builder/guide/chapter
  (:use #:common-lisp)
  (:export #:chapter-about #:chapter-body #:chapter-name #:chapter-search-rows
           #:chapter-sections #:chapter-title #:make-chapter))

(in-package #:ves-website/builder/guide/chapter)

;; Sections are pairs of an anchor and a title. Only a chapter that is made from the library
;; brings its own rows for the search.
(defstruct chapter
  name title about body sections search-rows)
