;;;; Turns the Parenscript in scripts/ into the JavaScript that the pages load.

(defpackage #:ves-website/builder/browser/scripts
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all #:scan)
  (:import-from #:parenscript #:*ps-gensym-counter* #:ps*)
  (:import-from #:ves-website/builder/browser/browser-forms)
  (:import-from #:ves-website/builder/common/files #:locate #:write-text)
  (:import-from #:ves-website/builder/common/texts #:replace-text)
  (:export #:compile-script #:write-scripts))

(in-package #:ves-website/builder/browser/scripts)

(defparameter *cleared-values* "(?m)^ *__PS_MV_REG = \\[\\];\\n")

(defun read-forms (path)
  (let ((*package* (find-package '#:ves-website/builder/browser/browser-forms)))
    (uiop:read-file-forms path :external-format :utf-8)))

(defun drop-cleared-values (code)
  "Parenscript clears a list of further values in each function, and no script here has any."
  (let ((plain-code (regex-replace-all *cleared-values* code "")))
    (when (scan "__PS_MV_REG" plain-code)
      (error "a script gives several values at once"))

    plain-code))

(defun compile-script (path)
  "One function around the whole script keeps its names out of the page.
Parenscript numbers some names, and a count from 0 gives a script the same names in every build."
  (let ((*ps-gensym-counter* 0))
    (drop-cleared-values (ps* `((lambda () ,@(read-forms path)))))))

(defun write-scripts ()
  (dolist (path (directory (locate "scripts/*.lisp")))
    (let ((name (replace-text (pathname-name path) "-" "_")))
      (write-text (locate "web/scripts/" name ".js")
                  (format nil "~a~%" (compile-script path))))))
