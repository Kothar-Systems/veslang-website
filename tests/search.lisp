;;;; Tests the search of the whole site.

(defpackage #:ves-website/tests/search
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser-forms #:select)
  (:import-from #:ves-website/tests/faults #:compare)
  (:import-from #:ves-website/tests/page
                #:ask #:click #:fill-in #:open-page #:press-key #:wait-until)
  (:export #:*tests*))

(in-package #:ves-website/tests/search)

;; What somebody types, and the title that has to come first.
(defparameter *answers*
  '(("GPIO::high" "GPIO::high") ("V0501" "V0501") ("if" "when")
    ("how do I wait" "Waiting on hardware") ("enum" "Choices")))

(defun find-first-title (page words)
  (fill-in page "#find" words)
  (wait-until page '(select "#found li"))

  (ask page '(@ (select "#found a > :first-child") text-content)))

(defun check-answers (site)
  (let ((page (open-page site "guide/dma.html")))
    (click page ".search-button")

    (loop for (words title) in *answers*
          append (compare (format nil "the first answer for ~a" words)
                          (find-first-title page words)
                          title))))

(defun check-nothing (site)
  (let ((page (open-page site "index.html")))
    (click page ".search-button")
    (fill-in page "#find" "qqzzy")
    (wait-until page '(select "#found .none"))

    '()))

(defun check-keys (site)
  (let ((page (open-page site "why.html")))
    (press-key page "/")
    (find-first-title page "GPIO::high")
    (press-key page "Enter")
    (wait-until page '(chain location href (includes "calls-chips.html#gpio")))
    (wait-until page '(= (@ document ready-state) "complete"))

    (press-key page "/")
    (wait-until page '(select "#site-search[open]"))
    (press-key page "Escape")
    (wait-until page '(select "#site-search:not([open])"))

    '()))

;; What somebody types into the side of the guide, and the title that has to come first.
(defparameter *side-answers*
  '(("journals" "Journals") ("owns" "owns") ("ves report" "ves report blinky")
    ("wait" "Waiting on hardware") ("V0302" "V0302") ("DMA::start" "DMA::start")
    ("saturat" "Wrapping and saturating")))

(defun find-first-side-title (page words)
  (fill-in page "#side-find" words)
  (wait-until page '(select "#side-found li"))

  (ask page '(@ (select "#side-found a > :first-child") text-content)))

(defun is-shown (page selector)
  (ask page `(> (@ (select ,selector) offset-height) 0)))

(defun check-side (site)
  (let ((page (open-page site "guide/dma.html")))
    (click page "#side-find")

    (append (loop for (words title) in *side-answers*
                  append (compare (format nil "the first answer in the side for ~a" words)
                                  (find-first-side-title page words)
                                  title))
            (compare "the contents beside answers" (is-shown page ".toc") nil)
            (compare "the field above answers" (is-shown page ".seek") t)
            (progn
              (press-key page "Escape")
              (compare "the contents after Escape" (is-shown page ".toc") t)))))

(defun check-side-link (site)
  (let ((page (open-page site "guide/dma.html")))
    (click page "#side-find")
    (find-first-side-title page "journals")
    (press-key page "Enter")
    (wait-until page '(chain location href (includes "guide/journals.html")))

    '()))

(defparameter *tests*
  '(("the first answer is the one a reader wants" . check-answers)
    ("the side of the guide finds titles, words, commands, calls and errors" . check-side)
    ("Enter follows an answer in the side of the guide" . check-side-link)
    ("it says so when nothing matches" . check-nothing)
    ("the slash opens it, Enter follows an answer and Escape closes it" . check-keys)))
