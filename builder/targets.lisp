;;;; The tables and counts of the page of targets.

(defpackage #:ves-website/builder/targets
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all)
  (:import-from #:ves-website/builder/files #:locate)
  (:import-from #:ves-website/builder/html #:element)
  (:import-from #:ves-website/builder/json #:field #:read-json)
  (:import-from #:ves-website/builder/results #:has-value)
  (:import-from #:ves-website/builder/texts #:join-lines #:split-words)
  (:export #:count-targets #:make-coming-table #:make-planned-lists #:make-today-table
           #:spell-today-count))

(in-package #:ves-website/builder/targets)

(defparameter *targets* (read-json (locate "data/targets.json")))

(defparameter *number-words*
  (split-words "None One Two Three Four Five Six Seven Eight Nine Ten Eleven Twelve"))

(defun is-today (target)
  "Whether version 6 builds for it."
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

(defun make-target-row (target make-run-cell)
  (element "tr" nil
           (element "td" nil (field target "name"))
           (element "td" nil (keep-names-whole (field target "chip")))
           (funcall make-run-cell target)))

(defun make-family-body (family targets make-run-cell)
  (element "tbody" nil
           (element "tr" nil
                    (element "th" '(:colspan "3" :scope "rowgroup") (field family "title")))
           (string #\Newline)
           (loop for target in targets
                 collect (make-target-row target make-run-cell)
                 collect (string #\Newline))))

(defun make-table (is-wanted run-head make-run-cell)
  "One group of rows for each family. RUN-HEAD is the head of the last column."
  (element "table" '(:class "rows kinds")
           (element "thead" nil
                    (element "tr" nil
                             (loop for head in (list "Target" "Processor" run-head)
                                   collect (element "th" '(:scope "col") head))))
           (join-lines (loop for family in (field *targets* "families")
                             for targets = (list-targets family is-wanted)
                             when targets
                               collect (make-family-body family targets make-run-cell)))))

(defun make-test-cell (target)
  (element "td" nil (field target "ran")))

(defun make-old-run-cell (target)
  (if (has-value target "state" "ran")
      (element "td" nil "Ran in an emulator")
      (element "td" '(:class "never") "Built, never run")))

(defun make-today-table ()
  (make-table #'is-today "How we test it" #'make-test-cell))

(defun make-coming-table ()
  (make-table (complement #'is-today) "Our first compiler" #'make-old-run-cell))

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
