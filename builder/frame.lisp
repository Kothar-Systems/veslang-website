;;;; A whole page: what stands around its text, and the text.

(defpackage #:ves-website/builder/frame
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/forms #:render)
  (:import-from #:ves-website/builder/page-body #:prepare-body)
  (:import-from #:ves-website/builder/page-foot #:make-foot)
  (:import-from #:ves-website/builder/page-head #:make-head)
  (:import-from #:ves-website/builder/page-top #:make-search-box #:make-top)
  (:import-from #:ves-website/builder/script-tags #:make-script-tags)
  (:import-from #:ves-website/builder/texts #:holds)
  (:import-from #:ves-website/builder/typeset #:typeset)
  (:export #:frame-page))

(in-package #:ves-website/builder/frame)

(defparameter *about*
  (uiop:strcat "Ves is a language for firmware, from watches to spacecraft. "
               "Thirteen bugs that C lets through, and what Ves says about each one."))

(defun name-body-class (kind scripts)
  "The styles keep room for the Copy button, which a script brings."
  (format nil "page-~a~:[~; with-copy~]" kind (member "copy" scripts :test #'string=)))

(defun frame-page (body &key title kind menu-name (path-to-root "") (about *about*) scripts)
  "BODY is HTML."
  (let ((page `(:html :lang "en"
                ,(make-head title about path-to-root)
                (:body :class ,(name-body-class kind scripts)
                 (:a :class "skip" :href "#main" "Skip to the text")
                 ,(make-top menu-name path-to-root)
                 ,(make-search-box)
                 (:raw ,(prepare-body body))
                 (:raw ,(make-script-tags scripts path-to-root))
                 ,(make-foot path-to-root (holds "id=\"stars\"" body))))))
    (format nil "<!DOCTYPE html>~%~a" (typeset (render page)))))
