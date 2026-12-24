;;;; Tests that pages fit small phones and very wide windows.

(defpackage #:ves-website/tests/sideways
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser/browser-forms #:select-all)
  (:import-from #:ves-website/tests/browser/page #:*phone* #:check-pages #:make-size)
  (:import-from #:ves-website/tests/browser/site-pages #:*all-pages* #:*main-pages*)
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

(defparameter *find-small-fields*
  '((defun describe-small-field (field)
      (let ((size (parse-float (@ (get-computed-style field) font-size))))
        (if (< size 16)
            (+ "an iPhone zooms into " (or (@ field id) (@ field name)) ", whose text has " size)
            nil)))

    (chain (select-all "input:not([type=radio], [type=checkbox]), select")
           (map describe-small-field)
           (filter *boolean))))

(defun check-fields (site)
  (check-pages site *main-pages* (list *phone*) *find-small-fields*))

(defun check-phone (site)
  (check-pages site *all-pages* (list *phone*) *find-wide-boxes*))

(defun check-extremes (site)
  (check-pages site *main-pages* (list *small-phone* *zoomed-out*) *find-wide-boxes*))

(defparameter *tests*
  '(("no field makes a phone zoom in" . check-fields)
    ("no page scrolls sideways on a phone" . check-phone)
    ("the main pages fit the smallest phone and a page zoomed far out" . check-extremes)))
