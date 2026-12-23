;;;; The colors of assembly.

(defpackage #:ves-website/builder/assembly
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all)
  (:import-from #:ves-website/builder/html #:escape-text)
  (:import-from #:ves-website/builder/matches #:find-matches #:found-groups)
  (:import-from #:ves-website/builder/spans #:make-span)
  (:import-from #:ves-website/builder/texts #:starts-with)
  (:export #:render-assembly))

(in-package #:ves-website/builder/assembly)

(defun find-head-class (word colon)
  (cond ((string/= colon "") "fn")
        ((starts-with "." word) "doc")
        (t "kw")))

(defun render-operands (operands)
  (regex-replace-all "\\b(r\\d+|lr|sp|pc)\\b|(#\\d+)"
                     (escape-text operands)
                     (lambda (operand register number)
                       (declare (ignore number))
                       (make-span (if register "type" "num") operand))
                     :simple-calls t))

(defun render-assembly (line)
  (let ((match (first (find-matches "^(\\s*)(\\.?\\w+)(:?)(.*)$" line))))
    (if match
        (destructuring-bind (indent word colon operands) (found-groups match)
          (list indent
                (make-span (find-head-class word colon) word)
                colon
                (render-operands operands)))
        (list (escape-text line)))))
