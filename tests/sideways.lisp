;;;; Tests that nothing scrolls sideways, on small phones and on very wide windows.

(defpackage #:ves-website/tests/sideways
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser-forms #:select-all)
  (:import-from #:ves-website/tests/page #:*phone* #:check-pages #:make-size)
  (:import-from #:ves-website/tests/site-pages #:*all-pages* #:*main-pages*)
  (:export #:*tests*))

(in-package #:ves-website/tests/sideways)

(defparameter *small-phone* (make-size :width 320 :height 640))
(defparameter *zoomed-out* (make-size :width 5760 :height 2169))

(defparameter *find-wide-boxes*
  '((defun is-too-wide (box)
      (and (> (@ box client-width) 0)
           (> (@ box scroll-width) (1+ (@ box client-width)))
           (/= (@ (get-computed-style box) overflow-x) "clip")))

    (defun list-wide-boxes ()
      (chain (list (@ document document-element))
             (concat (select-all "pre, .scroll, .said"))
             (filter is-too-wide)
             (map (lambda (box)
                    (+ (name-element box) " with " (cut-text (@ box text-content)))))))

    (chain document fonts ready (then list-wide-boxes))))

(defun check-phone (site)
  (check-pages site *all-pages* (list *phone*) *find-wide-boxes*))

(defun check-extremes (site)
  (check-pages site *main-pages* (list *small-phone* *zoomed-out*) *find-wide-boxes*))

(defparameter *tests*
  '(("no page scrolls sideways on a phone" . check-phone)
    ("the main pages fit the smallest phone and a page zoomed far out" . check-extremes)))
