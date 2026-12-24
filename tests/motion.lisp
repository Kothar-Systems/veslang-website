;;;; Tests the sky and the switch that stops all motion.

(defpackage #:ves-website/tests/motion
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser/browser-forms #:has-class #:select)
  (:import-from #:ves-website/tests/browser/page
                #:ask #:click #:open-page #:site-address #:visit #:wait-until)
  (:import-from #:ves-website/tests/faults #:compare #:expect)
  (:export #:*tests*))

(in-package #:ves-website/tests/motion)

(defun check-stars (site)
  (wait-until (open-page site "index.html") '(select "#stars.ready"))

  '())

(defun is-halted (page)
  (ask page '(has-class (@ document document-element) "halted")))

(defun read-switch (page)
  (ask page '(@ (select ".halt") text-content)))

(defun check-switch (site)
  (let ((page (open-page site "index.html")))
    (click page ".halt")

    (let ((words-when-halted (read-switch page))
          (was-halted (is-halted page)))
      (visit page (uiop:strcat (site-address site) "index.html"))
      (wait-until page '(has-class (@ document document-element) "halted"))
      (click page ".halt")

      (append (expect was-halted "a click stops nothing")
              (compare "the switch when all stands still" words-when-halted "Start the motion")
              (compare "the switch after two clicks" (read-switch page) "Stop the motion")
              (expect (not (is-halted page)) "a second click starts nothing")))))

(defparameter *tests*
  '(("the stars appear" . check-stars)
    ("the switch stops the motion and keeps it stopped after a reload" . check-switch)))
