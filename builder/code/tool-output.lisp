;;;; The words of a compiler or a program, as they came from it.

(defpackage #:ves-website/builder/code/tool-output
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/texts #:starts-with)
  (:import-from #:ves-website/builder/html/html #:element #:escape-text)
  (:export #:make-tool-lines))

(in-package #:ves-website/builder/code/tool-output)

(defun choose-line-look (line)
  (cond ((starts-with "error" line) "tl bad")
        ((starts-with " " line) "tl way")
        (t "tl")))

(defun make-tool-lines (lines)
  "Puts each line in a span, with errors in red and without the lines that name a file."
  (element "pre" nil
           (element "code" nil
                    (loop for line in lines
                          unless (starts-with "at src/" line)
                            collect (element "span"
                                             (list :class (choose-line-look line))
                                             (escape-text line))))))
