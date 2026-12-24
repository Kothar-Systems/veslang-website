;;;; Tests that a tab shows its pane and leaves the page as tall as it was.

(defpackage #:ves-website/tests/tabs
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser/browser-forms #:do-each #:select-all)
  (:import-from #:ves-website/tests/browser/page #:*desktop* #:*phone* #:check-pages)
  (:import-from #:ves-website/tests/browser/site-pages #:*main-pages*)
  (:export #:*tests*))

(in-package #:ves-website/tests/tabs)

(defparameter *find-tab-faults*
  '((defun find-height ()
      (@ document document-element scroll-height))

    (var first-height (find-height))
    (var faults (list))

    (defun check-choice (choice pane)
      (chain choice (click))

      (let ((change (- (find-height) first-height)))
        (when (> (abs change) 1)
          (chain faults (push (+ (@ choice id) " moves the page by " change)))))

      (when (/= (@ (get-computed-style pane) visibility) "visible")
        (chain faults (push (+ (@ choice id) " shows nothing")))))

    (do-each (tabs (select-all ".tabs"))
      (let ((panes (select-all ":scope > .pane" tabs)))
        (do-each ((choice place) (select-all ":scope > input" tabs))
          (check-choice choice (aref panes place)))))

    faults))

(defun check-tabs (site)
  (check-pages site
               (append *main-pages* '("guide/dma.html" "results/pid.html"))
               (list *phone* *desktop*)
               *find-tab-faults*))

(defparameter *tests* '(("each tab shows its pane and moves nothing" . check-tabs)))
