;;;; Tests that no star stands between the words of a text, where it reads as a comma or a point.

(defpackage #:ves-website/tests/stars
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser/browser-forms #:find-by-id)
  (:import-from #:ves-website/tests/browser/page #:*desktop* #:*phone* #:check-pages)
  (:import-from #:ves-website/tests/browser/site-pages #:*main-pages*)
  (:export #:*tests*))

(in-package #:ves-website/tests/stars)

;; The pictures of a scene have a shade of their own under the text, and the menu lies on them. On
;; a phone the text of the first scene stands below its picture.
(defparameter *find-bare-texts*
  '((var shaded (if (> inner-width 800) ".scene" ".scene:not(.lead), .film"))

    (defun has-ground (element layer)
      (let ((colour (@ (get-computed-style element layer) background-color)))
        (chain colour (starts-with "rgb("))))

    (defun is-opaque (element)
      (or (has-ground element) (has-ground element "::before")))

    (defun is-covered (element)
      (cond ((or (not element) (= element (@ document body))) false)
            ((is-opaque element) t)
            (t (is-covered (@ element parent-element)))))

    (defun is-bare (node)
      (let ((home (@ node parent-element)))
        (not (or (chain home (closest (+ shaded ", .hero, .top, .skip, .unseen, dialog")))
                 (is-covered home)))))

    (if (find-by-id "stars")
        (chain (list-text-nodes (@ document body))
               (filter is-bare)
               (map (lambda (node)
                      (+ "stars show behind " (cut-text (@ node text-content)) " in "
                         (name-element (@ node parent-element))))))
        (list))))

(defun check-texts (site)
  (check-pages site *main-pages* (list *phone* *desktop*) *find-bare-texts*))

(defparameter *tests*
  '(("no star stands between the words of a text" . check-texts)))
