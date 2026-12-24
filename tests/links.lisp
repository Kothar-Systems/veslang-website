;;;; Tests that a link or a button answers only where its words are.

(defpackage #:ves-website/tests/links
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser/browser-forms #:select-all)
  (:import-from #:ves-website/tests/browser/page #:*desktop* #:*phone* #:check-pages)
  (:import-from #:ves-website/tests/browser/site-pages #:*main-pages*)
  (:export #:*tests*))

(in-package #:ves-website/tests/links)

(defparameter *find-far-answers*
  '((var most-spare 24)

    (defun is-plain (element)
      (let ((style (get-computed-style element)))
        (and (= (@ style background-color) "rgba(0, 0, 0, 0)")
             (= (@ style border-top-width) "0px"))))

    (defun measure-spare (element)
      (let ((box (find-box element))
            (text (find-box (select-text element))))
        (max (- (@ text left) (@ box left))
             (- (@ box right) (@ text right)))))

    (defun is-far (element)
      (and (is-visible element)
           (chain element text-content (trim))
           (not (chain element (closest ".skip, .brand, dialog, .filters")))
           (is-plain element)
           (> (measure-spare element) most-spare)))

    (chain (select-all "a, button, label")
           (filter is-far)
           (map (lambda (element)
                  (+ (cut-text (@ element text-content)) " answers far from its words"))))))

(defun check-links (site)
  (check-pages site
               (append *main-pages* '("guide/index.html"))
               (list *phone* *desktop*)
               *find-far-answers*))

(defparameter *tests* '(("a link answers only at its words" . check-links)))
