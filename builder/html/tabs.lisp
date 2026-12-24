;;;; Tabs that open a pane with no script.

(defpackage #:ves-website/builder/html/tabs
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/html/html #:element #:open-tag)
  (:export #:make-tab))

(in-package #:ves-website/builder/html/tabs)

(defun make-tab (group name label &key is-open)
  "The panes come after all the tabs of a group, in the same order."
  (let ((id (format nil "~a-~a" group name)))
    (list (open-tag "input" :type "radio" :name group :id id :checked is-open)
          (element "label" (list :for id) label))))
