;;;; Reads the rules of the grammar page.

(defpackage #:ves-website/tools/grammar/rules
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:all-matches-as-strings #:split)
  (:import-from #:ves-website/builder/code/ves-tokens #:is-one-of)
  (:import-from #:ves-website/builder/common/matches #:find-matches #:found-groups)
  (:import-from #:ves-website/builder/common/texts #:split-at-first)
  (:export #:alternative-name #:alternative-number #:alternative-parts #:find-alternatives
           #:read-rules))

(in-package #:ves-website/tools/grammar/rules)

(defparameter *token-kinds*
  '("text" "quantity" "decimal" "integer" "TypeName" "name" "NL" "doc_tag" "keyword" "line"))

;; One way to write a rule. Each has a number of its own.
(defstruct alternative
  name parts number)

(defstruct rules
  (alternatives (make-hash-table :test #'equal))
  (alternative-count 0)
  (group-count 0))

(defun find-alternatives (rules name)
  "All ways to write a rule, or NIL when no rule has the name."
  (gethash name (rules-alternatives rules)))

(defun add-alternative (rules name parts)
  (let ((alternative (make-alternative :name name
                                       :parts (coerce parts 'simple-vector)
                                       :number (incf (rules-alternative-count rules)))))
    (push alternative (gethash name (rules-alternatives rules)))))

(defun add-repeat (rules group)
  "A rule that stands for the group any number of times."
  (let ((repeat (uiop:strcat group ".repeat")))
    (add-alternative rules repeat '())
    (add-alternative rules repeat (list group repeat))

    repeat))

(defun add-group (rules name bracket parts)
  "Gives a name for the group, and the parts behind its bracket as a second value."
  (let* ((group (format nil "~a.~d" name (incf (rules-group-count rules))))
         (parts-behind (rest (add-alternatives rules group parts))))
    (when (string= bracket "[")
      (add-alternative rules group '()))

    (values (if (string= bracket "{") (add-repeat rules group) group)
            parts-behind)))

(defun add-alternatives (rules name parts)
  "Reads up to the bracket that closes this group, and gives the parts from there on."
  (let ((sequence '()))
    (loop until (or (null parts) (is-one-of '("]" "}" ")") (first parts)))
          do (let ((part (pop parts)))
               (cond ((string= part "|")
                      (add-alternative rules name (reverse sequence))
                      (setf sequence '()))

                     ((is-one-of '("[" "{" "(") part)
                      (multiple-value-bind (group parts-behind) (add-group rules name part parts)
                        (push group sequence)
                        (setf parts parts-behind)))

                     (t
                      (push part sequence)))))

    (add-alternative rules name (reverse sequence))

    parts))

(defun split-parts (body)
  (all-matches-as-strings "\"[^\"]*\"|'[^']*'|\\w+|[\\[\\]{}()|]" body))

(defun split-rules (block)
  "Each rule begins at the start of a line, and goes on in the lines with an indent."
  (split "\\n(?=\\w+ = )" (string-trim '(#\Newline) block)))

(defun read-rules (page)
  "The alternatives of each rule. Options and repeats get rules of their own."
  (let ((rules (make-rules)))
    (dolist (fence (find-matches "(?sm)^```grammar\\n(.*?)^```$" page))
      (dolist (rule (split-rules (first (found-groups fence))))
        (multiple-value-bind (name body) (split-at-first " = " rule)
          (unless (is-one-of *token-kinds* name)
            (add-alternatives rules name (split-parts body))))))

    rules))
