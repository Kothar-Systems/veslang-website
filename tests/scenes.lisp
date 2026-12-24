;;;; Tests the scenes of the front page and the numbers beside them.

(defpackage #:ves-website/tests/scenes
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser-forms #:has-class #:select #:select-all)
  (:import-from #:ves-website/tests/faults #:compare #:expect)
  (:import-from #:ves-website/tests/page
                #:*phone* #:ask #:open-page #:rest-in-page #:run-forms #:scroll-to #:wait-until)
  (:export #:*tests*))

(in-package #:ves-website/tests/scenes)

(defparameter *list-bright-scenes*
  '((chain (select-all ".scene")
           (filter (lambda (scene)
                     (and (select ".proof" scene) (not (has-class scene "deep")))))
           (map (lambda (scene) (@ scene id))))))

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

(defun check-jump (site)
  "A credit that stays bright would stand behind the menu."
  (let ((page (open-page site "index.html")))
    (ask page '(scroll-to 0 (@ document document-element scroll-height)))
    (rest-in-page page 0.3)

    (loop for name in (run-forms page *list-bright-scenes*)
          collect (format nil "~a stays bright" name))))

(defun check-fixed-films (site)
  "The search of a browser scrolls each box around the words that it finds."
  (let ((page (open-page site "index.html" :size *phone*)))
    (ask page '(chain (select "#moon") (scroll-into-view (create inline "end"))))

    (compare "the scroll of the film"
             (ask page '(@ (select "#thruster .film") scroll-left))
             0)))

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
    ("a jump over the scenes leaves none of them bright" . check-jump)
    ("nothing scrolls inside of a film" . check-fixed-films)
    ("the counter runs while it is on the screen" . check-counter)
    ("the count of cars ends at the number of the recall" . check-recall)))
