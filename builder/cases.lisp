;;;; The famous bugs, each as C beside Ves, with what the tools said about them.

(defpackage #:ves-website/builder/cases
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/files #:locate)
  (:import-from #:ves-website/builder/highlight #:highlight #:make-code-box)
  (:import-from #:ves-website/builder/html #:element)
  (:import-from #:ves-website/builder/json #:field #:read-json)
  (:import-from #:ves-website/builder/programs #:read-program)
  (:import-from #:ves-website/builder/tabs #:make-tab)
  (:import-from #:ves-website/builder/texts #:ends-with #:read-numbers #:split-lines)
  (:import-from #:ves-website/builder/tool-output #:make-tool-lines)
  (:export #:find-case-program #:find-tool-result #:has-tool-result #:list-case-programs
           #:make-case #:make-case-listing))

(in-package #:ves-website/builder/cases)

(defparameter *cases* (read-json (locate "cases/cases.json")))
(defparameter *tool-results* (read-json (locate "cases/said.json")))
(defparameter *looks* '(("bug" . "code") ("stop" . "code stopped") ("fix" . "code fixed")))

(defparameter *labels*
  '(("bug" . "C code") ("stop" . "Ves code") ("fix" . "Ves code, corrected")))

(defun list-case-programs (case-name)
  (field *cases* case-name))

(defun find-case-program (case-name kind)
  (field (list-case-programs case-name) kind))

(defun find-tool-result (case-name kind)
  (field (field *tool-results* case-name) kind))

(defun has-tool-result (case-name kind)
  (and (find-tool-result case-name kind) t))

(defun quote-tool (kind tool-result)
  "The error for a program that the build refused, or what any other program printed."
  (let ((output (field tool-result "output")))
    (cond ((string= kind "stop") (make-tool-lines (field tool-result "says")))
          (output (make-tool-lines (split-lines output))))))

(defun find-word (words kind)
  (cdr (assoc kind words :test #'string=)))

(defun make-case-listing (case-name kind program tool-result)
  "The kind is bug, stop or fix."
  (let* ((file (field program "file"))
         (path (format nil "cases/~a/~a" case-name file))
         (source (read-program path (field program "lines")))
         (language (if (ends-with ".c" file) "c" "ves")))
    (element "figure" (list :class (find-word *looks* kind))
             (make-code-box (highlight source language (read-numbers (field program "mark")))
                            :role "region"
                            :aria-label (find-word *labels* kind))
             (element "div" '(:class "said")
                      (element "b" nil (field program "note"))
                      (quote-tool kind tool-result)))))

(defun make-kind-listing (case-name kind)
  (make-case-listing case-name
                     kind
                     (find-case-program case-name kind)
                     (find-tool-result case-name kind)))

(defun make-single-tab (label listing)
  (element "div" '(:class "tabs")
           (element "span" '(:class "tab") label)
           (element "div" '(:class "pane open") listing)))

(defun make-pane (listing)
  (element "div" '(:class "pane") listing))

(defun make-fix-tabs (case-name)
  (element "div" '(:class "tabs" :role "group" :aria-label "Ves")
           (make-tab case-name "stop" "Ves" :is-open t)
           (make-tab case-name "fix" "The fix")
           (make-pane (make-kind-listing case-name "stop"))
           (make-pane (make-kind-listing case-name "fix"))))

(defun make-case (case-name)
  "The C beside the Ves. A bug that Ves cleans up by itself has no refused program."
  (element "div" '(:class "pair proof")
           (make-single-tab "C" (make-kind-listing case-name "bug"))
           (if (find-case-program case-name "stop")
               (make-fix-tabs case-name)
               (make-single-tab "Ves" (make-kind-listing case-name "fix")))))
