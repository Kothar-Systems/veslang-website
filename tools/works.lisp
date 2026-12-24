;;;; Writes data/works.json from the report of the compiler on what works. The words are the path
;;;; of the report and its date, as the page shows it.

(defpackage #:ves-website/tools/works
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:create-scanner #:scan #:split)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text)
  (:import-from #:ves-website/builder/common/json
                #:field #:list-values #:make-object #:read-json #:write-json)
  (:import-from #:ves-website/builder/common/texts
                #:holds #:join-texts #:split-lines #:starts-with)
  (:export #:main))

(in-package #:ves-website/tools/works)

(defparameter *heads* '("part" "works on" "proven by" "missing"))
(defparameter *nothing* '("" "none" "nothing" "no"))

;; Words that only the makers of the compiler understand.
(defparameter *team-note*
  (create-scanner (join-texts "|" '("tests/" "reports/" "\\d\\d:\\d\\d" "full test"
                                    "[Nn]o report" "`\\w+\\.(?:py|lisp)`" "\\bB\\d+\\b"
                                    "\\(\\d\\d\\)"))))

(defparameter *measured* '("Size with" "Instructions run" "Vector loops against"))

(defun split-cells (line)
  (let ((row (string-trim " " line)))
    (loop for cell in (split "(?<!\\\\)\\|" (string-trim "|" row) :limit 100)
          collect (string-trim " " cell))))

(defun read-heads (cells)
  "The places of the four heads in a row, or NIL for a row that lacks one."
  (let* ((names (loop for cell in cells
                      collect (string-trim "*` " (string-downcase cell))))
         (places (loop for head in *heads*
                       collect (position head names :test #'string=))))
    (and (notany #'null places) places)))

(defun is-rule (cells)
  (scan "^[-: ]*$" (join-texts "" cells)))

(defun make-row (cells places)
  (apply #'make-object
         (loop for head in *heads*
               for place in places
               collect head
               collect (nth place cells))))

(defun read-rows (report)
  "The rows of each table that has all four heads, in any order."
  (let ((places nil)
        (rows '()))
    (dolist (line (split-lines report))
      (if (starts-with "|" (string-left-trim " " line))
          (let* ((cells (split-cells line))
                 (new-places (read-heads cells)))
            (cond (new-places
                   (setf places new-places))

                  ((and places (not (is-rule cells)))
                   (push (make-row cells places) rows))))

          (setf places nil)))

    (nreverse rows)))

(defun is-measured (row)
  "Whether the site has its own numbers for a row."
  (some (lambda (start) (starts-with start (field row "part"))) *measured*))

(defun fits-edit (row edit)
  (and (string= (field row "part") (field edit "part"))
       (string= (field row (field edit "field")) (field edit "was"))))

(defun find-stale-edits (rows edits)
  "The edits whose words the report no longer holds."
  (remove-if (lambda (edit)
               (some (lambda (row) (fits-edit row edit)) rows))
             edits))

(defun apply-edits (row edits)
  "Puts the words of the site into a row."
  (dolist (edit edits)
    (when (fits-edit row edit)
      (setf (gethash (field edit "field") row) (field edit "now")))))

(defun rename-part (row names)
  (setf (gethash "part" row) (field names (field row "part") (field row "part"))))

(defun clear-nothing (row)
  (let ((missing (string-right-trim "." (string-downcase (field row "missing")))))
    (when (member missing *nothing* :test #'string=)
      (setf (gethash "missing" row) ""))))

(defun has-team-note (row)
  (scan *team-note* (join-texts " " (list-values row))))

(defun write-works (rows date)
  (write-json (locate "data/works.json") (make-object "when" date "rows" rows))

  (format t "~d parts, ~d with nothing missing~%"
          (length rows)
          (count "" rows :key (lambda (row) (field row "missing")) :test #'string=)))

(defun main (words)
  (destructuring-bind (report date) words
    (let* ((rows (remove-if #'is-measured (read-rows (read-text report))))
           (edits (read-json (locate "data/works_edits.json")))
           (names (read-json (locate "data/works_names.json")))
           (stale-edits (find-stale-edits rows edits)))
      (dolist (row rows)
        (apply-edits row edits)
        (rename-part row names)
        (clear-nothing row))

      (let ((noted-rows (remove-if-not #'has-team-note rows)))
        (loop for edit in stale-edits
              do (format t "the report changed: ~a, ~a~%" (field edit "part") (field edit "field")))

        (loop for row in noted-rows
              do (format t "this part holds a note of the makers: ~a~%" (field row "part")))

        (cond ((null rows)
               (format t "the report has no table with the four heads~%")
               nil)

              ((or stale-edits noted-rows)
               (format t "data/works.json stays as it was~%")
               nil)

              (t
               (write-works rows date)
               t))))))
