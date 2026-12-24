;;;; Writes data/library.json from the plan of the library and the last commit of the compiler.
;;;; The first word is the folder of the compiler. With check behind it the file stays as it is,
;;;; and the tool only says whether it still fits.

(defpackage #:ves-website/tools/stdlib
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text)
  (:import-from #:ves-website/builder/common/json
                #:field #:list-values #:make-object #:read-json #:write-json)
  (:import-from #:ves-website/builder/common/texts #:join-texts #:make-title-case #:split-words)
  (:import-from #:ves-website/tools/library/modules #:list-committed-names #:list-draft-names)
  (:import-from #:ves-website/tools/library/plan
                #:find-plan-faults #:plan-row-planned-names #:plan-row-present-names
                #:plan-row-purpose #:read-families)
  (:export #:main))

(in-package #:ves-website/tools/stdlib)

;; Which names the compiler has, in its last commit and in its working folder.
(defstruct names
  committed drafts)

(defun keep-names (wanted-names known-names)
  (remove-if-not (lambda (name) (member name known-names :test #'string=)) wanted-names))

(defun find-word (words row)
  "What the site says of a row beside the plan."
  (field (field words "modules") (first (plan-row-planned-names row)) (make-object)))

(defun describe-module (words row)
  (or (field (find-word words row) "does")
      (make-title-case (plan-row-purpose row))))

(defun find-present-names (row names)
  (or (keep-names (plan-row-planned-names row) (names-committed names))
      (keep-names (plan-row-present-names row) (names-committed names))))

(defun make-present-row (words row present-names)
  (let ((word (find-word words row)))
    (make-object "name" (join-texts " " present-names)
                 "does" (describe-module words row)
                 "link" (field word "link" "")
                 "functions" (field word "functions" ""))))

(defun make-coming-row (words row names)
  (let ((draft (first (keep-names (append (plan-row-planned-names row)
                                          (plan-row-present-names row))
                                  (names-drafts names)))))
    (make-object "name" (or draft (first (plan-row-planned-names row)))
                 "does" (describe-module words row)
                 "planned" (null draft))))

(defun make-family (words title rows names)
  "A family with its title on the site and the rows that are there, or NIL without any."
  (let* ((site-title (field (field words "titles") title title))
         (present-rows (loop for row in rows
                             for present-names = (find-present-names row names)
                             when present-names
                               collect (make-present-row words row present-names)))
         (all-rows (append (field (field words "more") site-title) present-rows)))
    (when all-rows
      (make-object "title" site-title "rows" all-rows))))

(defun list-coming-rows (words families names)
  (loop for (nil . rows) in families
        append (loop for row in rows
                     unless (find-present-names row names)
                       collect (make-coming-row words row names))))

(defun sort-plan (plan words names)
  "Sorts the names of the plan into families that are there and names still to come."
  (let ((families (read-families plan)))
    (make-object "there" (loop for (title . rows) in families
                               for family = (make-family words title rows names)
                               when family
                                 collect family)
                 "coming" (coerce (list-coming-rows words families names) 'vector))))

(defun list-used-names (words)
  "The names that the lists of tasks and of further rows hold."
  (append (loop for group in (read-json (locate "data/tasks.json"))
                append (loop for (nil nil names) in (field group "tasks")
                             append (split-words names)))
          (loop for rows in (list-values (field words "more"))
                append (loop for row in rows
                             append (split-words (field row "name"))))))

(defun find-missing-names (words names)
  "Names that a page uses and the last commit lacks."
  (loop for name in (list-used-names words)
        when (and (upper-case-p (char name 0))
                  (not (keep-names (list name) (names-committed names))))
          collect (format nil "~a is not in the last commit" name)))

(defun list-names (library)
  (loop for family in (field library "there")
        append (loop for row in (field family "rows")
                     append (split-words (field row "name")))))

(defun print-names (title names)
  (let ((single-names (sort (remove-duplicates names :test #'string=) #'string<)))
    (format t "~a: ~:[nothing~;~:*~{~a~^, ~}~]~%" title single-names)))

(defun print-changes (names old-names)
  (print-names "new in the library" (set-difference names old-names :test #'string=))
  (print-names "gone or renamed" (set-difference old-names names :test #'string=)))

(defun count-single (names)
  (length (remove-duplicates names :test #'string=)))

(defun main (arguments)
  (destructuring-bind (folder-name &optional mode) arguments
    (let* ((folder (uiop:ensure-directory-pathname folder-name))
           (plan (read-text (merge-pathnames "reports/Stdlib modules.md" folder)))
           (words (read-json (locate "data/library_words.json")))
           (names (make-names :committed (list-committed-names folder)
                              :drafts (list-draft-names folder)))
           (library (sort-plan plan words names))
           (library-names (list-names library))
           (old-names (list-names (read-json (locate "data/library.json"))))
           (faults (append (find-plan-faults plan words) (find-missing-names words names))))
      (print-changes library-names old-names)
      (format t "~{fault: ~a~%~}" faults)

      (cond ((equal mode "check")
             (and (null faults)
                  (null (set-exclusive-or library-names old-names :test #'string=))))

            (t
             (write-json (locate "data/library.json") library)
             (format t "~d there, ~d to come~%"
                     (count-single library-names)
                     (length (field library "coming")))

             (null faults))))))
