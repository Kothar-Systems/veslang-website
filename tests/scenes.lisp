;;;; Tests the scenes of the front page and the numbers beside them.

(defpackage #:ves-website/tests/scenes
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser-forms #:has-class #:select)
  (:import-from #:ves-website/tests/faults #:expect)
  (:import-from #:ves-website/tests/page
                #:ask #:open-page #:rest-in-page #:scroll-to #:wait-until)
  (:export #:*tests*))

(in-package #:ves-website/tests/scenes)

(defun check-film (site)
  (let ((page (open-page site "index.html")))
    (scroll-to page "#boeing787")
    (wait-until page '(@ (select "#boeing787 video") src))

    '()))

(defun has-ground (page)
  (ask page '(has-class (select ".top") "over")))

(defun check-menu (site)
  (let ((page (open-page site "index.html")))
    (scroll-to page "#boeing787")
    (rest-in-page page 0.3)

    (let ((has-ground-on-picture (has-ground page)))
      (scroll-to page "#boeing787 .after")
      (wait-until page '(select "#boeing787.deep"))

      (append (expect (not has-ground-on-picture) "the menu hides the picture")
              (expect (has-ground page) "the menu has no ground over code")))))

(defun read-counter (page)
  (ask page '(@ (select "[data-reading=ticks]") text-content)))

(defun check-counter (site)
  (let ((page (open-page site "index.html")))
    (scroll-to page "#boeing787")
    (rest-in-page page 0.6)

    (let ((earlier (read-counter page)))
      (rest-in-page page 0.4)

      (expect (string/= earlier (read-counter page)) "the counter stands at ~a" earlier))))

(defun check-recall (site)
  (let ((page (open-page site "index.html")))
    (scroll-to page "#flash")
    (wait-until page '(= (@ (select "[data-reading=cars]") text-content) "134,951"))

    '()))

(defparameter *tests*
  '(("a film loads when its scene comes near" . check-film)
    ("the menu stands on a picture and gets a ground over code" . check-menu)
    ("the counter runs while it is on the screen" . check-counter)
    ("the count of cars ends at the number of the recall" . check-recall)))
