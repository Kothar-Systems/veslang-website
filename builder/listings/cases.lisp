;;;; The famous bugs, each as C beside Ves, with what the tools said about them.

(defpackage #:ves-website/builder/listings/cases
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all)
  (:import-from #:ves-website/builder/code/highlight #:highlight #:make-code-box)
  (:import-from #:ves-website/builder/code/tool-output #:make-tool-lines)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/json #:field #:read-json)
  (:import-from #:ves-website/builder/common/texts #:ends-with #:read-numbers #:split-lines)
  (:import-from #:ves-website/builder/html/html #:element)
  (:import-from #:ves-website/builder/html/tabs #:make-tab)
  (:import-from #:ves-website/builder/listings/programs #:read-program)
  (:export #:find-case-program #:find-tool-result #:has-tool-result #:list-case-programs
           #:make-case #:make-case-listing))

(in-package #:ves-website/builder/listings/cases)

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

(defun find-shown-place (line spans)
  "Where a line of the file stands in a listing of these parts, with an empty line between them."
  (loop with above = 0
        for span in (uiop:split-string spans :separator ",")
        for numbers = (read-numbers span)
        when (member line numbers)
          return (+ above 1 (position line numbers))
        do (incf above (1+ (length numbers)))))

(defun count-from-listing (message spans)
  "The message with the lines counted as the listing shows them. NIL for SPANS shows them all."
  (if spans
      (regex-replace-all "on line (\\d+)"
                         message
                         (lambda (words number)
                           (let ((place (find-shown-place (parse-integer number) spans)))
                             (if place (format nil "on line ~d" place) words)))
                         :simple-calls t)
      message))

(defun quote-tool (kind tool-result spans)
  "The error for a program that the build refused, or what any other program printed."
  (let ((output (field tool-result "output")))
    (cond ((string= kind "stop")
           (make-tool-lines (map 'list
                                 (lambda (message) (count-from-listing message spans))
                                 (field tool-result "says"))))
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
                      (quote-tool kind tool-result (field program "lines"))))))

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
