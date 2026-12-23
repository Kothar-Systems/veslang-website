;;;; The head, the menu and the foot around every page.

(defpackage #:ves-website/builder/frame
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/files #:locate #:read-text)
  (:import-from #:ves-website/builder/html #:element #:escape-quoted)
  (:import-from #:ves-website/builder/page-body #:prepare-body)
  (:import-from #:ves-website/builder/script-tags #:make-script-tags)
  (:import-from #:ves-website/builder/texts #:fill-template #:holds #:join-lines)
  (:import-from #:ves-website/builder/typeset #:typeset)
  (:import-from #:ves-website/builder/web-addresses #:stamp-file)
  (:export #:frame-page))

(in-package #:ves-website/builder/frame)

(defparameter *head* (read-text (locate "builder/templates/head.html")))
(defparameter *foot* (read-text (locate "builder/templates/foot.html")))

(defparameter *about*
  (uiop:strcat "Ves is a language for firmware, from watches to spacecraft. "
               "Thirteen bugs that C lets through, and what Ves says about each one."))

(defparameter *star-credit*
  (format nil "<p class=\"source\">Stars: Yale Bright Star Catalogue</p>~%"))

(defparameter *menu*
  '(("why" "why.html" "Why Ves") ("benchmarks" "benchmarks.html" "Benchmarks")
    ("ecosystem" "ecosystem.html" "Ecosystem") ("targets" "targets.html" "Targets")
    ("guide" "guide/index.html" "Guide") ("sponsor" "sponsor.html" "Sponsor")))

(defun make-menu (current path-to-root)
  (join-lines
   (loop for (name address label) in *menu*
         collect (element "a"
                          (list :href (uiop:strcat path-to-root address)
                                :aria-current (and (equal name current) "page"))
                          label))))

(defun make-head (title kind menu-name path-to-root about)
  (fill-template *head*
                 (list :title (escape-quoted title)
                       :kind kind
                       :menu (make-menu menu-name path-to-root)
                       :root path-to-root
                       :about (escape-quoted about)
                       :style (stamp-file "style.css"))))

(defun make-foot (body path-to-root)
  (fill-template *foot*
                 (list :root path-to-root
                       :star-credit (if (holds "id=\"stars\"" body) *star-credit* ""))))

(defun frame-page (body &key title kind menu-name (path-to-root "") (about *about*) scripts)
  (uiop:strcat (make-head title kind menu-name path-to-root about)
               (typeset (prepare-body body))
               (make-script-tags scripts path-to-root)
               (typeset (make-foot body path-to-root))))
