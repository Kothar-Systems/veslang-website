;;;; The rules of the grammar page beside those of the reference.

(defpackage #:ves-website/tools/grammar/reference
  (:use #:common-lisp)
  (:import-from #:cl-ppcre
                #:all-matches-as-strings #:regex-replace-all #:register-groups-bind #:split)
  (:import-from #:ves-website/builder/common/files #:read-text)
  (:import-from #:ves-website/builder/common/json #:field #:list-keys #:list-pairs)
  (:import-from #:ves-website/builder/common/matches #:find-matches #:found-groups)
  (:import-from #:ves-website/builder/common/texts
                #:join-texts #:split-lines #:split-words #:starts-with)
  (:import-from #:ves-website/builder/guide/sources #:locate-chapter)
  (:export #:find-grammar-faults))

(in-package #:ves-website/tools/grammar/reference)

;; Rules that the reference leaves open or states in words. tools/grammar reads code by them.
(defparameter *filled-in*
  '("call" "core_type" "expr" "fname" "pattern" "record_value" "statement"))

(defun read-rule-name (line)
  (register-groups-bind (name) ("^(\\w+) = " line)
    name))

(defun cut-note (line)
  "The line without a note that stands four spaces or more behind it."
  (first (split "(?<=\\S) {4,}" line)))

(defun add-block-rules (rules block)
  "A line with an indent goes on with the rule above it, and the first text of a rule stays."
  (let ((name nil))
    (dolist (line (split-lines block))
      (let ((head (read-rule-name line)))
        (cond (head
               (setf name head)

               (unless (field rules name)
                 (setf (gethash name rules) (cut-note line))))

              ((and name (starts-with "  " line))
               (setf (gethash name rules)
                     (format nil "~a ~a" (field rules name) (string-trim " " line))))

              (t
               (setf name nil)))))))

(defun even-spaces (text)
  (join-texts " " (split-words text)))

(defun read-rules (text)
  "Each grammar rule by its name, with the spaces evened out and no note behind it."
  (let ((rules (make-hash-table :test #'equal)))
    (dolist (fence (find-matches "(?sm)^```[a-z]*\\n(.*?)^```$" text))
      (add-block-rules rules (first (found-groups fence))))

    (loop for (name . rule) in (list-pairs rules)
          do (setf (gethash name rules) (even-spaces rule)))

    rules))

(defun find-used-names (rules)
  (loop for (nil . rule) in (list-pairs rules)
        append (all-matches-as-strings "\\w+" (regex-replace-all "\"[^\"]*\"" rule ""))))

(defun find-different-rules (page-rules reference-rules)
  (loop for (name . rule) in (list-pairs page-rules)
        for wanted-rule = (field reference-rules name)
        when (and wanted-rule
                  (not (member name *filled-in* :test #'string=))
                  (string/= rule wanted-rule))
          collect (format nil "~a differs" name)))

(defun find-missing-rules (page-rules reference-rules)
  (let ((used-names (find-used-names page-rules)))
    (loop for name in (sort (list-keys reference-rules) #'string<)
          when (and (member name used-names :test #'string=)
                    (not (field page-rules name)))
            collect (format nil "~a is missing" name))))

(defun find-grammar-faults (reference)
  "Compares the rules of the grammar page, and the rules they name, with the reference."
  (let ((reference-rules (read-rules reference))
        (page-rules (read-rules (read-text (locate-chapter "grammar")))))
    (append (find-different-rules page-rules reference-rules)
            (find-missing-rules page-rules reference-rules))))
