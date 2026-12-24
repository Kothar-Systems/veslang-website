;;;; Tests that every width of window has a menu, as links on one line or as a button.

(defpackage #:ves-website/tests/menu
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser/browser-forms #:select #:select-all)
  (:import-from #:ves-website/tests/browser/page
                #:*phone* #:ask #:check-pages #:click #:make-size #:open-page #:wait-until)
  (:import-from #:ves-website/tests/faults #:compare #:expect)
  (:export #:*tests*))

(in-package #:ves-website/tests/menu)

(defparameter *pages* '("index.html" "targets.html" "guide/dma.html"))

;; Phones upright and on their side, tablets, and windows on both sides of each change.
(defparameter *widths* '(320 390 600 800 801 820 844 932 1000 1001 1024 1350 1920))

(defparameter *find-menu-faults*
  '((defun is-drawn (element)
      (> (@ element offset-width) 0))

    (defun count-lines (links)
      (@ (new (*set (chain links (map (lambda (link) (@ (find-box link) top)))))) size))

    (let* ((links (chain (select-all "#menu a") (filter is-drawn)))
           (has-button (is-drawn (select ".menu-button")))
           (faults (list)))
      (unless (or has-button (length links))
        (chain faults (push "there is no menu")))

      (when (> (count-lines links) 1)
        (chain faults (push "the menu breaks into two lines")))

      faults)))

(defun list-sizes ()
  (loop for width in *widths*
        collect (make-size :width width :height 700)))

(defun check-widths (site)
  (check-pages site *pages* (list-sizes) *find-menu-faults*))

(defun check-button (site)
  (let ((page (open-page site "guide/dma.html" :size *phone*)))
    (click page ".menu-button")
    (wait-until page '(select "#menu:popover-open"))

    (append (compare "the links in the open menu"
                     (ask page '(length (select-all "#menu:popover-open a")))
                     8)
            (progn
              (click page ".menu-button")
              (expect (ask page '(not (select "#menu:popover-open")))
                      "a second click leaves the menu open")))))

(defparameter *tests*
  '(("every width has a menu on one line or a button for it" . check-widths)
    ("the button opens the menu and closes it" . check-button)))
