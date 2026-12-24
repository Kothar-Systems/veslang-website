;;;; The shape of a row in the index of the search.

(defpackage #:ves-website/builder/search/row
  (:use #:common-lisp)
  (:export #:list-row-fields #:make-search-row #:search-row-link))

(in-package #:ves-website/builder/search/row)

;; The other words are what readers may type for it that the page does not say.
(defstruct search-row
  kind page title link text (other-words ""))

(defun list-row-fields (row)
  (list (search-row-kind row)
        (search-row-page row)
        (search-row-title row)
        (search-row-link row)
        (search-row-text row)
        (search-row-other-words row)))
