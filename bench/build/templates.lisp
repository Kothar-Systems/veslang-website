;;;; Fills in the templates of projects and link scripts.

(defpackage #:ves-website/bench/build/templates
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all)
  (:export #:fill-template))

(in-package #:ves-website/bench/build/templates)

(defun find-value (name values)
  (or (getf values (intern (string-upcase (substitute #\- #\_ name)) :keyword))
      (error "the template asks for ~a, and nothing has that name" name)))

(defun fill-template (template values)
  "Puts the values in the place of their names, which stand in braces. VALUES is a property list."
  (regex-replace-all "\\{([a-z_]+)\\}"
                     template
                     (lambda (mark name)
                       (declare (ignore mark))
                       (find-value name values))
                     :simple-calls t))
