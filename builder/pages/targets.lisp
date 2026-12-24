;;;; The tables and counts of the page of targets.

(defpackage #:ves-website/builder/pages/targets
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all)
  (:import-from #:ves-website/builder/benchmarks/results #:has-value)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/json #:field #:read-json)
  (:import-from #:ves-website/builder/common/texts #:join-lines #:split-words)
  (:import-from #:ves-website/builder/html/html #:element)
  (:export #:count-targets #:make-coming-table #:make-planned-lists #:make-today-table
           #:spell-today-count))

(in-package #:ves-website/builder/pages/targets)

(defparameter *targets* (read-json (locate "data/targets.json")))

(defparameter *number-words*
  (split-words "None One Two Three Four Five Six Seven Eight Nine Ten Eleven Twelve"))

(defun is-today (target)
  "Whether today's Ves builds for it."
  (has-value target "state" "today"))

(defun list-targets (family is-wanted)
  (remove-if-not is-wanted (field family "targets")))

(defun count-wanted (is-wanted)
  (loop for family in (field *targets* "families")
        sum (length (list-targets family is-wanted))))

(defun count-targets ()
  (count-wanted (constantly t)))

(defun spell-today-count ()
  (let ((number (count-wanted #'is-today)))
    (or (nth number *number-words*)
        (format nil "~d" number))))

(defun keep-names-whole (text)
  "Keeps a name with a hyphen on one line."
  (regex-replace-all "\\b\\w+-\\w+\\b\\+?" text "<span class=\"s\">\\&</span>"))

(defstruct column
  heading make-cell)

(defun make-name-cell (target)
  (element "td" nil (field target "name")))

(defun make-chip-cell (target)
  (element "td" nil (keep-names-whole (field target "chip"))))

(defun make-old-run-cell (target)
  (if (has-value target "state" "ran")
      (element "td" nil "Built and ran")
      (element "td" '(:class "never") "Built, never run")))

(defparameter *columns*
  (list (make-column :heading "Target" :make-cell #'make-name-cell)
        (make-column :heading "Processor" :make-cell #'make-chip-cell)))

(defparameter *old-run-column*
  (make-column :heading "Our first compiler" :make-cell #'make-old-run-cell))

(defun make-target-row (target columns)
  (element "tr" nil
           (loop for column in columns
                 collect (funcall (column-make-cell column) target))))

(defun make-family-body (family targets columns)
  (element "tbody" nil
           (element "tr" nil
                    (element "th"
                             (list :colspan (format nil "~d" (length columns)) :scope "rowgroup")
                             (field family "title")))
           (string #\Newline)
           (loop for target in targets
                 collect (make-target-row target columns)
                 collect (string #\Newline))))

(defun make-table (is-wanted columns)
  "One group of rows for each family."
  (element "table" '(:class "rows kinds")
           (element "thead" nil
                    (element "tr" nil
                             (loop for column in columns
                                   collect (element "th"
                                                    '(:scope "col")
                                                    (column-heading column)))))
           (join-lines (loop for family in (field *targets* "families")
                             for targets = (list-targets family is-wanted)
                             when targets
                               collect (make-family-body family targets columns)))))

(defun make-today-table ()
  (make-table #'is-today *columns*))

(defun make-coming-table ()
  (make-table (complement #'is-today) (append *columns* (list *old-run-column*))))

(defun make-planned-section (title anchor rows)
  (element "section" nil
           (element "h2" (list :id anchor) title)
           (element "dl" nil
                    (loop for row in rows
                          collect (element "div" nil
                                           (element "dt" nil (field row "name"))
                                           (element "dd" nil
                                                    (keep-names-whole (field row "about"))))))))

(defun make-planned-lists ()
  (join-lines (list "<div class=\"split planned-lists\">"
                    (make-planned-section "Planned architectures"
                                          "planned"
                                          (field *targets* "planned"))
                    (make-planned-section "Planned processor features"
                                          "features"
                                          (field *targets* "features"))
                    "</div>")))
