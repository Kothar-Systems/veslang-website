;;;; The plan of the library, as its report in the folder of the compiler states it.

(defpackage #:ves-website/tools/library/plan
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:scan #:split)
  (:import-from #:ves-website/builder/common/json #:field #:list-pairs)
  (:import-from #:ves-website/builder/common/matches #:find-matches #:found-groups)
  (:import-from #:ves-website/builder/common/texts #:split-at-first #:split-lines)
  (:export #:find-plan-faults #:plan-row-planned-names #:plan-row-present-names
           #:plan-row-purpose #:read-families))

(in-package #:ves-website/tools/library/plan)

;; The present names are the modules that do the job of the planned ones today.
(defstruct plan-row
  planned-names purpose present-names)

(defun list-marked-names (cell)
  (loop for match in (find-matches "`([\\w:]+)`" cell)
        collect (first (found-groups match))))

(defun read-plan-row (line)
  "NIL for a line that is no row of four cells with names in the first one."
  (let ((cells (mapcar (lambda (cell) (string-trim " " cell))
                       (split "\\|" (string-trim "|" (string-trim " " line)) :limit 100))))
    (when (and (= (length cells) 4)
               (scan "^`\\w+`(?:, `\\w+`)*$" (first cells)))
      (make-plan-row :planned-names (list-marked-names (first cells))
                     :purpose (second cells)
                     :present-names (list-marked-names (fourth cells))))))

(defun read-families (plan)
  "Pairs of a heading of the plan that has a table, and the rows of the table."
  (loop for section in (rest (split "(?m)^## " plan))
        for (title body) = (multiple-value-list (split-at-first (string #\Newline) section))
        for rows = (remove nil (mapcar #'read-plan-row (split-lines body)))
        when rows
          collect (cons title rows)))

(defun list-purposes (plan)
  "Pairs of the first name of a row and its purpose."
  (loop for (nil . rows) in (read-families plan)
        append (loop for row in rows
                     collect (cons (first (plan-row-planned-names row))
                                   (plan-row-purpose row)))))

(defun find-plan-faults (plan words)
  "Names whose words stand for a text the plan has changed or dropped."
  (let ((purposes (list-purposes plan)))
    (loop for (name . word) in (list-pairs (field words "modules"))
          for purpose = (cdr (assoc name purposes :test #'string=))
          for known-purpose = (field word "was" purpose)
          when (null purpose)
            collect (format nil "the plan has no ~a any more" name)
          when (and purpose (string/= purpose known-purpose))
            collect (format nil "~a says something else in the plan: ~a" name purpose))))
