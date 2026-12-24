;;;; Tests the search in the side of the guide.

(defpackage #:ves-website/tests/search
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser/browser-forms #:select)
  (:import-from #:ves-website/tests/browser/page
                #:*desktop* #:*phone* #:ask #:click #:fill-in #:open-page #:press-key
                #:wait-until)
  (:import-from #:ves-website/tests/faults #:compare)
  (:export #:*tests*))

(in-package #:ves-website/tests/search)

;; What somebody types, and the title that has to come first.
(defparameter *answers*
  '(("GPIO::high" "GPIO::high") ("V0501" "V0501") ("if" "when")
    ("how do I wait" "Waiting on hardware") ("enum" "Choices") ("journals" "Journals")
    ("owns" "owns") ("ves report" "ves report blinky") ("wait" "Waiting on hardware")
    ("V0302" "V0302") ("DMA::start" "DMA::start") ("saturat" "Wrapping and saturating")))

(defun find-first-title (page words)
  (fill-in page "#side-find" words)
  (wait-until page '(select "#side-found li"))

  (ask page '(@ (select "#side-found a > :first-child") text-content)))

(defun is-shown (page selector)
  (ask page `(> (@ (select ,selector) offset-height) 0)))

(defun check-answers (site)
  (let ((page (open-page site "guide/dma.html")))
    (click page "#side-find")

    (append (loop for (words title) in *answers*
                  append (compare (format nil "the first answer for ~a" words)
                                  (find-first-title page words)
                                  title))
            (compare "the contents beside answers" (is-shown page ".toc") nil)
            (compare "the field above answers" (is-shown page ".seek") t)
            (progn
              (press-key page "Escape")
              (compare "the contents after Escape" (is-shown page ".toc") t)))))

(defun check-nothing (site)
  (let ((page (open-page site "guide/dma.html")))
    (click page "#side-find")
    (fill-in page "#side-find" "qqzzy")
    (wait-until page '(select "#side-found .none"))

    '()))

(defun check-keys (site size)
  (let ((page (open-page site "guide/dma.html" :size size)))
    (press-key page "/")
    (wait-until page '(= (@ document active-element id) "side-find"))

    (find-first-title page "journals")
    (press-key page "Enter")
    (wait-until page '(chain location href (includes "guide/journals.html")))

    '()))

(defun check-keys-on-phone (site)
  (check-keys site *phone*))

(defun check-keys-on-desk (site)
  (check-keys site *desktop*))

(defparameter *tests*
  '(("the first answer is the one a reader wants" . check-answers)
    ("it says so when nothing matches" . check-nothing)
    ("the slash finds the field and Enter follows an answer" . check-keys-on-desk)
    ("the search works on a phone" . check-keys-on-phone)))
