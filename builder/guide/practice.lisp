;;;; The questions of the practice page.

(defpackage #:ves-website/builder/guide/practice
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/code/highlight #:highlight #:make-code-box)
  (:import-from #:ves-website/builder/code/tool-output #:make-tool-lines)
  (:import-from #:ves-website/builder/common/json #:field)
  (:import-from #:ves-website/builder/html/html #:element #:mark-code)
  (:export #:make-question))

(in-package #:ves-website/builder/guide/practice)

(defun make-question (source verdict reason)
  (let ((message (field verdict "says")))
    (element "figure" '(:class "code")
             (make-code-box (highlight source "ves"))
             (element "details" '(:class "answer")
                      (element "summary" nil "Does it build?")
                      (element "p" nil
                               (format nil "<b>~:[Yes~;No~].</b> ~a" message (mark-code reason)))
                      (and message (make-tool-lines (list (first message))))))))
