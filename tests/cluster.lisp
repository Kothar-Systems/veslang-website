;;;; Tests the boards that take over from each other.

(defpackage #:ves-website/tests/cluster
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser/browser-forms #:select-all)
  (:import-from #:ves-website/tests/browser/page
                #:ask #:click #:open-page #:rest-in-page #:wait-until)
  (:import-from #:ves-website/tests/faults #:compare)
  (:export #:*tests*))

(in-package #:ves-website/tests/cluster)

(defun name-switch (board)
  "The button of a board. The boards count from 0."
  (format nil ".board:nth-child(~d of .board) button" (1+ board)))

(defun read-texts (page selector)
  (ask page `(chain (select-all ,selector) (map (lambda (element) (@ element text-content))))))

(defun check-first-loss (site)
  (let ((page (open-page site "ecosystem.html")))
    (click page (name-switch 0))
    (wait-until page '(= (length (select-all ".news li")) 2))

    (append (compare "the news"
                     (read-texts page ".news li")
                     '("Board 0 lost its power." "after 450 ms Board 1 drives the motor now."))
            (compare "the loads"
                     (read-texts page ".load")
                     '("no power" "busy 80 % of the time" "busy 40 % of the time")))))

(defun check-second-loss (site)
  (let ((page (open-page site "ecosystem.html")))
    (click page (name-switch 0))
    (rest-in-page page 1)
    (click page (name-switch 1))
    (rest-in-page page 1.5)

    (let ((news (read-texts page ".news li")))
      (unless (some (lambda (line) (search "Only one board is left" line)) news)
        (list (format nil "the news is ~{~a~^ / ~}" news))))))

(defparameter *tests*
  '(("a second board takes over the motor" . check-first-loss)
    ("the last board stops the motor" . check-second-loss)))
