;;;; Tests that text keeps away from the edge of its box, and that no box is empty at its end.

(defpackage #:ves-website/tests/padding
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser/browser-forms #:select-all)
  (:import-from #:ves-website/tests/browser/page #:*desktop* #:*phone* #:check-pages)
  (:import-from #:ves-website/tests/browser/site-pages #:*main-pages*)
  (:export #:*tests*))

(in-package #:ves-website/tests/padding)

(defparameter *pages*
  (append *main-pages* '("guide/index.html" "guide/dma.html" "guide/practice.html")))

(defparameter *find-tight-texts*
  '((var least-gap 8)
    (var least-gap-of-code 3)
    (var least-gap-of-page 16)
    (var ground (@ (get-computed-style (@ document document-element)) background-color))

    (defun has-edge (element)
      (let* ((style (get-computed-style element))
             (color (@ style background-color)))
        (or (and (/= color "rgba(0, 0, 0, 0)") (/= color ground))
            (> (parse-float (@ style border-left-width)) 0))))

    (defun find-home (element)
      "The nearest element around the text that has a ground or a border of its own."
      (cond ((or (not element) (= element (@ document body))) nil)
            ((has-edge element) element)
            (t (find-home (@ element parent-element)))))

    (defun find-least-gap (home)
      (cond ((chain home (matches "code, .best")) least-gap-of-code)
            ((>= (@ home offset-width) (- inner-width 2)) least-gap-of-page)
            (t least-gap)))

    (defun is-left-out (element)
      (or (and (chain element (matches "code"))
               (> (length (chain element (get-client-rects))) 1))
          (chain element (closest ".skip, .unseen, .top, .ln, .copy, select, dialog"))))

    (defun measure-gap (node home)
      (let ((text (find-box (select-text node)))
            (edge (find-box home)))
        (min (- (@ text left) (@ edge left))
             (- (@ edge right) (@ text right)))))

    (defun describe-tight-text (node)
      (let ((home (find-home (@ node parent-element))))
        (if (or (not home) (is-left-out (@ node parent-element)))
            nil
            (let ((gap (measure-gap node home)))
              (if (< gap (find-least-gap home))
                  (+ (cut-text (@ node text-content)) " stands " (round gap)
                     " pixels from the edge of " (name-element home))
                  nil)))))

    (chain (list-text-nodes (@ document body)) (map describe-tight-text) (filter *boolean))))

;; Boxes that share their rows with others end where the longest of them ends.
(defparameter *find-empty-ends*
  '((var most-empty 64)

    (defun is-own-box (box)
      (and (not (chain box (closest ".proof, .tabs.many")))
           (is-visible box)
           (> (length (list-text-nodes box)) 0)))

    (defun find-last-line (box)
      (chain (list-text-nodes box)
             (reduce (lambda (most node) (max most (@ (find-box (select-text node)) bottom)))
                     0)))

    (defun describe-empty-end (box)
      (let ((empty (- (@ (find-box box) bottom) (find-last-line box))))
        (if (> empty most-empty)
            (+ (name-element box) " ends with " (round empty) " empty pixels")
            nil)))

    (chain (select-all "main .code, main .beside")
           (filter is-own-box)
           (map describe-empty-end)
           (filter *boolean))))

(defun check-gaps (site)
  (check-pages site *pages* (list *phone* *desktop*) *find-tight-texts*))

(defun check-ends (site)
  (check-pages site *pages* (list *phone* *desktop*) *find-empty-ends*))

(defparameter *tests*
  '(("text keeps away from the edge of its box" . check-gaps)
    ("a box ends where its text ends" . check-ends)))
