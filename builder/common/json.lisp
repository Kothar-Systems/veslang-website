;;;; JSON files as lists, strings, numbers and tables that keep the order of their keys.

(defpackage #:ves-website/builder/common/json
  (:use #:common-lisp)
  (:import-from #:com.inuoe.jzon #:parse #:stringify)
  (:import-from #:ves-website/builder/common/files #:read-text #:write-text)
  (:export #:field #:list-keys #:list-pairs #:list-values #:make-object #:parse-json
           #:quote-json #:read-json #:write-json))

(in-package #:ves-website/builder/common/json)

(defun simplify-table (table)
  (maphash (lambda (key value)
             (setf (gethash key table) (simplify value)))
           table)

  table)

(defun simplify (value)
  "Turns arrays into lists, and null into NIL."
  (cond ((hash-table-p value) (simplify-table value))
        ((simple-vector-p value) (map 'list #'simplify value))
        ((eq value 'null) nil)
        (t value)))

(defun parse-json (text)
  "Takes strings of any length, since a picture from the browser is one string."
  (simplify (parse text :max-string-length nil)))

(defun read-json (path)
  (parse-json (read-text path)))

(defun field (object name &optional default)
  (gethash name object default))

(defun make-object (&rest names-and-values)
  (loop with object = (make-hash-table :test #'equal)
        for (name value) on names-and-values by #'cddr
        do (setf (gethash name object) value)
        finally (return object)))

;; SBCL goes through a table in the order in which its keys came, as long as none was removed.
(defun list-pairs (object)
  (loop for key being the hash-keys of object using (hash-value value)
        collect (cons key value)))

(defun list-keys (object)
  (mapcar #'car (list-pairs object)))

(defun list-values (object)
  (mapcar #'cdr (list-pairs object)))

(defun quote-json (value)
  "A text, a number or a truth value as JSON writes it."
  (stringify value))

;; How many spaces stand in front of a line for each level.
(defvar *indent* 1)

(defun print-items (output opening closing items depth print-item)
  "Prints each item on a line of its own."
  (flet ((start-line (depth)
           (format output "~%~a" (make-string (* depth *indent*) :initial-element #\Space))))
    (write-char opening output)

    (loop for (item . others) on items
          do (start-line (1+ depth))
             (funcall print-item item)
          when others
            do (write-char #\, output))

    (when items
      (start-line depth))

    (write-char closing output)))

(defun print-value (value output depth)
  "Lists and vectors are arrays. NIL is false, so an array that may be empty is a vector."
  (flet ((print-inner (inner)
           (print-value inner output (1+ depth)))
         (print-pair (pair)
           (format output "~a: " (quote-json (car pair)))
           (print-value (cdr pair) output (1+ depth))))
    (cond ((hash-table-p value)
           (print-items output #\{ #\} (list-pairs value) depth #'print-pair))
          ((or (consp value) (simple-vector-p value))
           (print-items output #\[ #\] (coerce value 'list) depth #'print-inner))
          (t (write-string (quote-json value) output)))))

(defun write-json (path value &key (indent 1))
  (let ((*indent* indent))
    (write-text path
                (with-output-to-string (output)
                  (print-value value output 0)
                  (terpri output)))))
