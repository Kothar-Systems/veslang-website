;;;; Tests that no text lies on another one and nothing leaves the side of the page.

(defpackage #:ves-website/tests/overlaps
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser/browser-forms #:do-each #:select-all)
  (:import-from #:ves-website/tests/browser/page #:*desktop* #:*phone* #:check-pages #:make-size)
  (:import-from #:ves-website/tests/browser/site-pages #:*main-pages*)
  (:export #:*tests*))

(in-package #:ves-website/tests/overlaps)

(defparameter *pages*
  (append *main-pages* '("guide/index.html" "guide/dma.html" "guide/registers.html")))

(defparameter *tablet* (make-size :width 1000 :height 800))

(defparameter *find-overlaps*
  '((var least-width 3)
    (var least-height 5)
    (var faults (list))

    (defun is-text-of-page (node)
      (not (chain node parent-element (closest "pre, .copy, .skip, .unseen, .toc, dialog"))))

    (defun list-pieces-of-text (node)
      (chain *array
             (from (chain (select-text node) (get-client-rects)))
             (map (lambda (box)
                    (create box box
                            home (@ node parent-element)
                            name (cut-text (@ node text-content)))))))

    (defun list-texts ()
      (chain (list-text-nodes (@ document body))
             (filter is-text-of-page)
             (flat-map list-pieces-of-text)))

    (defun is-control (element)
      (and (is-visible element)
           (not (chain element (closest ".copy, dialog")))))

    (defun list-controls ()
      (chain (select-all "button, input, .button, pre")
             (filter is-control)
             (map (lambda (element)
                    (create box (find-box element) home element name (name-element element))))))

    (defun is-nested (first second)
      (or (chain first home (contains (@ second home)))
          (chain second home (contains (@ first home)))))

    (defun is-overlapping (first second)
      (let ((right (min (@ first box right) (@ second box right)))
            (left (max (@ first box left) (@ second box left)))
            (bottom (min (@ first box bottom) (@ second box bottom)))
            (top (max (@ first box top) (@ second box top))))
        (and (> (- right left) least-width)
             (> (- bottom top) least-height))))

    (defun check-pair (first second)
      (when (and (is-overlapping first second) (not (is-nested first second)))
        (chain faults (push (+ (@ first name) " lies on " (@ second name))))))

    (var pieces (chain (list-texts) (concat (list-controls))))

    (do-each ((first place) pieces)
      (do-each (second (chain pieces (slice (1+ place))))
        (check-pair first second)))

    faults))

(defparameter *find-text-off-page*
  '((defun is-off-page (node)
      (let ((box (find-box (select-text node))))
        (and (not (chain node parent-element (closest ".skip, .unseen, dialog")))
             (or (< (@ box left) -1)
                 (> (@ box right) (1+ inner-width))))))

    (chain (list-text-nodes (@ document body))
           (filter is-off-page)
           (map (lambda (node) (+ (cut-text (@ node text-content)) " leaves the page"))))))

(defun check-overlaps (site)
  (check-pages site *pages* (list *phone* *tablet* *desktop*) *find-overlaps*))

(defun check-edges (site)
  (check-pages site *pages* (list *phone* *desktop*) *find-text-off-page*))

(defparameter *tests*
  '(("no text lies on another one" . check-overlaps)
    ("no text leaves the page" . check-edges)))
