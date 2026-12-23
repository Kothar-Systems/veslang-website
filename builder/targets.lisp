;;;; The tables and counts of the page of targets.

(defpackage #:ves-website/builder/targets
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all)
  (:import-from #:ves-website/builder/files #:locate)
  (:import-from #:ves-website/builder/html #:element)
  (:import-from #:ves-website/builder/json #:field #:read-json)
  (:import-from #:ves-website/builder/results #:has-value)
  (:import-from #:ves-website/builder/texts #:join-lines #:replace-text #:split-words)
  (:export #:count-targets #:make-planned-lists #:make-target-table #:spell-target-count))

(in-package #:ves-website/builder/targets)

(defparameter *targets* (read-json (locate "data/targets.json")))

(defparameter *number-words*
  (split-words "none one two three four five six seven eight nine ten eleven twelve"))

(defun is-in-state (target state)
  (has-value target "state" state))

(defun count-targets (&optional state)
  "Counts the targets in a state, or all of them."
  (loop for family in (field *targets* "families")
        sum (count-if (lambda (target) (or (null state) (is-in-state target state)))
                      (field family "targets"))))

(defun spell-target-count (state)
  (let ((number (count-targets state)))
    (or (nth number *number-words*)
        (format nil "~d" number))))

(defun keep-names-whole (text)
  "Keeps a name with a hyphen on one line."
  (regex-replace-all "\\b\\w+-\\w+\\b\\+?" text "<span class=\"s\">\\&</span>"))

(defun name-image (target)
  (replace-text (replace-text (field target "image") "Flat" "flat") "Disk" "disk"))

(defun make-target-item (target)
  (element "li" nil
           (field target "board")
           (element "span" nil (format nil "~a (~a)" (field target "chip") (name-image target)))))

(defun make-state-head (state)
  (let ((name (field state "name")))
    (element "th" '(:scope "col")
             (element "b" (list :class name) (field state "title"))
             (element "span" nil (format nil "~d targets" (count-targets name)))
             (element "p" nil (field state "about")))))

(defun make-state-cell (state targets)
  (let* ((name (field state "name"))
         (present-targets (remove-if-not (lambda (target) (is-in-state target name)) targets)))
    (element "td" (list :class name)
             (when present-targets
               (list (element "b" (list :class name) (field state "title"))
                     (element "ul" nil (mapcar #'make-target-item present-targets)))))))

(defun make-family-row (family)
  (let* ((title (field family "title"))
         (anchor (regex-replace-all "[^a-z0-9]" (string-downcase title) "-"))
         (cells (loop for state in (field *targets* "states")
                      collect (make-state-cell state (field family "targets")))))
    (element "tr" (list :id anchor)
             (element "th" '(:scope "row") (keep-names-whole title))
             (string #\Newline)
             (loop for cell in cells
                   collect cell
                   collect (string #\Newline)))))

(defun make-target-table ()
  "One row for each processor family and one column for each state."
  (let ((heads (mapcar #'make-state-head (field *targets* "states")))
        (rows (mapcar #'make-family-row (field *targets* "families")))
        (corner (element "th" '(:scope "col")
                         (element "span" '(:class "unseen") "Processor family"))))
    (element "table" '(:class "matrix")
             (element "thead" nil (element "tr" nil corner heads))
             (element "tbody" nil
                      (string #\Newline)
                      (join-lines rows)
                      (string #\Newline)))))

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
