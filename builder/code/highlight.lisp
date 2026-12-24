;;;; Turns code into HTML with one element for each line.

(defpackage #:ves-website/builder/code/highlight
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:count-matches)
  (:import-from #:ves-website/builder/code/assembly #:render-assembly)
  (:import-from #:ves-website/builder/code/foreign-code #:render-foreign-line)
  (:import-from #:ves-website/builder/code/foreign-languages #:find-language)
  (:import-from #:ves-website/builder/code/grammar-text #:render-rule-line)
  (:import-from #:ves-website/builder/code/terminal-text #:render-command #:render-output)
  (:import-from #:ves-website/builder/code/ves-code #:render-ves)
  (:import-from #:ves-website/builder/common/texts
                #:holds #:join-texts #:split-lines #:trim-line-ends)
  (:import-from #:ves-website/builder/html/html #:element #:escape-text #:open-tag)
  (:export #:highlight #:make-code-box #:make-fold-switch))

(in-package #:ves-website/builder/code/highlight)

(defparameter *line-renderers*
  '(("asm" . render-assembly) ("sh" . render-command) ("out" . render-output)
    ("grammar" . render-rule-line)))

(defparameter *most-open-lines* 28)

(defun render-code (lines language)
  (let ((foreign-language (find-language language))
        (renderer (or (cdr (assoc language *line-renderers* :test #'string=)) 'escape-text)))
    (cond ((string= language "ves") (render-ves lines))
          (foreign-language
           (mapcar (lambda (line) (render-foreign-line line foreign-language)) lines))
          (t (mapcar renderer lines)))))

(defun count-inset (line)
  (or (position #\Space line :test-not #'char=) (length line)))

(defun is-carets (line)
  (let ((word (string-trim " " line)))
    (and (string/= word "")
         (every (lambda (letter) (char= letter #\^)) word))))

(defun make-line (line code is-marked)
  (let ((css-class (format nil "ln~:[~; hit~]~:[~; carets~]" is-marked (is-carets line)))
        (inset (count-inset line)))
    (element "span"
             (list :class css-class
                   :style (and (plusp inset) (format nil "--in: ~d" inset)))
             (if (listp code) code (list code))
             (string #\Newline))))

(defun highlight (source language &optional marked-lines)
  "The marked lines count from 1."
  (let ((lines (split-lines (trim-line-ends source))))
    (join-texts ""
                (loop for line in lines
                      for code in (render-code lines language)
                      for number from 1
                      collect (make-line line code (member number marked-lines))))))

(defun make-code-box (code &rest attributes)
  "The box that a reader can scroll with the keys."
  (element "pre" (list* :tabindex 0 attributes) (element "code" nil code)))

(defun make-fold-switch (body)
  "A listing with a marked line stays open, since the fold would hide the line it is about."
  (let ((line-count (count-matches "<span class=\"ln" body)))
    (if (or (<= line-count *most-open-lines*)
            (holds "<span class=\"ln hit" body))
        ""
        (element "label" '(:class "whole")
                 (open-tag "input" :type "checkbox")
                 (element "span" '(:class "more-lines")
                          (format nil "Show all ~d lines" line-count))
                 (element "span" '(:class "fewer-lines") "Show fewer lines")))))
