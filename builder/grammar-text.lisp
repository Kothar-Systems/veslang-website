;;;; The colors of the grammar rules.

(defpackage #:ves-website/builder/grammar-text
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all #:scan-to-strings)
  (:import-from #:ves-website/builder/html #:escape-quoted)
  (:import-from #:ves-website/builder/matches #:split-around)
  (:import-from #:ves-website/builder/spans #:make-span)
  (:import-from #:ves-website/builder/texts #:cut-start)
  (:export #:render-rule-line))

(in-package #:ves-website/builder/grammar-text)

(defun render-piece (piece)
  (if (find (char piece 0) "\"'")
      (make-span "str" piece)
      (regex-replace-all "[\\[\\]{}()|=]"
                         (escape-quoted piece)
                         "<span class=\"op\">\\&</span>")))

(defun render-rule-line (line)
  (let ((name (or (scan-to-strings "^\\w+(?= = )" line) "")))
    (list (if (string= name "") "" (make-span "fn" name))
          (mapcar #'render-piece
                  (split-around "\"[^\"]*\"|'[^']*'" (cut-start name line))))))
