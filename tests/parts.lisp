;;;; Tests the smaller moving parts: charts, groups, answers and copying.

(defpackage #:ves-website/tests/parts
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser/browser-forms #:select #:select-all)
  (:import-from #:ves-website/builder/common/json #:make-object)
  (:import-from #:ves-website/tests/browser/devtools #:send-command)
  (:import-from #:ves-website/tests/browser/page
                #:*phone* #:ask #:click #:open-page #:page-browser #:scroll-to #:wait-until)
  (:import-from #:ves-website/tests/faults #:compare)
  (:export #:*tests*))

(in-package #:ves-website/tests/parts)

(defun check-race (site)
  (let ((page (open-page site "benchmarks.html")))
    (scroll-to page ".bars")
    (wait-until page '(select ".bars.run"))

    '()))

(defun check-group (site)
  (let ((page (open-page site "works.html#secrets" :size *phone*)))
    (wait-until page '(select "#secrets[open]"))

    (compare "the open groups" (ask page '(length (select-all ".group[open]"))) 1)))

(defun check-answer (site)
  (let ((page (open-page site "guide/practice.html")))
    (click page ".answer summary")
    (wait-until page '(is-visible (select ".answer p")))

    '()))

(defun allow-clipboard (page)
  (send-command (page-browser page) "Browser.grantPermissions"
                (make-object "permissions" (vector "clipboardReadWrite"
                                                   "clipboardSanitizedWrite"))))

(defun check-copy (site)
  (let ((page (open-page site "guide/start.html")))
    (allow-clipboard page)
    (click page "figure.code .copy")
    (wait-until page '(= (@ (select "figure.code .copy") text-content) "Copied"))

    (compare "the copied listing"
             (ask page '(chain navigator
                               clipboard
                               (read-text)
                               (then (lambda (text) (chain text (trim))))))
             (ask page '(chain (select "figure.code:has(.copy) pre") text-content (trim))))))

(defparameter *tests*
  '(("the bars of a chart run when it comes into view" . check-race)
    ("a link opens its group on a phone" . check-group)
    ("an answer of the practice page opens" . check-answer)
    ("the button copies a listing as it stands" . check-copy)))
