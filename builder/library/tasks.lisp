;;;; What a reader wants to do, with the page that teaches it and the names it takes.

(defpackage #:ves-website/builder/library/tasks
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:all-matches-as-strings)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/json #:field #:read-json)
  (:import-from #:ves-website/builder/common/texts #:cut-start)
  (:import-from #:ves-website/builder/html/html #:element)
  (:export #:make-task-list))

(in-package #:ves-website/builder/library/tasks)

(defun make-task (task)
  "A name that starts with a dollar sign is a command of two words."
  (destructuring-bind (text link names) task
    (element "div" nil
             (element "dt" nil (element "a" (list :href link) text))
             (element "dd" nil
                      (element "ul" nil
                               (loop for name in (all-matches-as-strings "\\$ves \\w+|[\\w:]+"
                                                                         names)
                                     for code = (element "code" nil (cut-start "$" name))
                                     collect (element "li" nil code)))))))

(defun make-task-group (group)
  (element "div" '(:class "family")
           (element "h3" nil (field group "title"))
           (element "dl" nil (mapcar #'make-task (field group "tasks")))))

(defun make-task-list ()
  (element "div" '(:class "directory tasks")
           (mapcar #'make-task-group (read-json (locate "data/tasks.json")))))
