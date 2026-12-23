;;;; The questions of the practice page.

(defpackage #:ves-website/builder/practice
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/highlight #:highlight #:make-code-box)
  (:import-from #:ves-website/builder/html #:element #:mark-code)
  (:import-from #:ves-website/builder/json #:field)
  (:import-from #:ves-website/builder/tool-output #:make-tool-lines)
  (:export #:make-question))

(in-package #:ves-website/builder/practice)

(defun make-question (source verdict reason)
  (let ((message (field verdict "says")))
    (element "figure" '(:class "code")
             (make-code-box (highlight source "ves"))
             (element "details" '(:class "answer")
                      (element "summary" nil "Does it build?")
                      (element "p" nil
                               (format nil "<b>~:[Yes~;No~].</b> ~a" message (mark-code reason)))
                      (and message (make-tool-lines (list (first message))))))))
