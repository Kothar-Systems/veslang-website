;;;; The page of what works and what's missing.

(defpackage #:ves-website/builder/pages/works
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all #:register-groups-bind)
  (:import-from #:ves-website/builder/common/json #:field)
  (:import-from #:ves-website/builder/common/texts
                #:join-lines #:join-texts #:make-slug #:make-title-case #:starts-with)
  (:import-from #:ves-website/builder/html/html #:element #:mark-code)
  (:import-from #:ves-website/builder/pages/works-groups
                #:*not-there* #:group-parts #:has-gap #:is-there #:list-parts)
  (:export #:count-parts #:make-figure #:make-jump-list #:make-part-list))

(in-package #:ves-website/builder/pages/works)

(defparameter *part-anchors* '(("Lost updates" . "gap") ("Journals" . "journals")))

(defun is-kind (row kind)
  (cond ((string= kind "all") t)
        ((string= kind "whole") (not (has-gap row)))
        ((string= kind "gap") (and (has-gap row) (is-there row)))
        ((string= kind "none") (not (is-there row)))
        (t (error "no part of the compiler is ~a" kind))))

(defun keep-names-whole (text)
  "Keeps the name of a processor on one line."
  (regex-replace-all "\\b(RISC-V|Arm) (32|64)\\b"
                     (mark-code text)
                     "<span class=\"s\">\\1 \\2</span>"))

(defun make-cell-text (text)
  (let ((marked-text (keep-names-whole text)))
    (if (or (starts-with "<" marked-text) (starts-with "x86" marked-text))
        marked-text
        (make-title-case marked-text))))

(defun tally-parts (rows)
  (let* ((gap-count (count-if #'has-gap rows))
         (whole-count (- (length rows) gap-count)))
    (if (some #'is-there rows)
        (join-texts ", "
                    (append (and (plusp whole-count)
                                 (list (format nil "~d complete" whole-count)))
                            (and (plusp gap-count)
                                 (list (format nil "~d with a gap" gap-count)))))
        (format nil "~d parts" (length rows)))))

(defun make-group-anchor (group)
  (if (string= group *not-there*) "missing" (make-slug group)))

(defun make-jump-list ()
  (element "ul" '(:class "jump")
           (loop for (group . rows) in (group-parts)
                 for address = (uiop:strcat "#" (make-group-anchor group))
                 collect (element "li" nil
                                  (element "a" (list :href address) group)
                                  (element "span" nil (tally-parts rows))))))

(defun find-part-anchor (part)
  (cdr (assoc-if (lambda (start) (starts-with start part)) *part-anchors*)))

(defun make-proof-side (row)
  (let ((proof (field row "proven by"))
        (gap (field row "missing")))
    (element "div" nil
             (and (string/= proof "")
                  (element "p" nil (make-cell-text proof)))
             (and (string/= gap "")
                  (element "p" '(:class "lacks")
                           (element "b" nil "Missing")
                           (make-cell-text gap))))))

(defun make-part (row)
  (let ((part (field row "part")))
    (element "div" (list :class "part" :id (find-part-anchor part))
             (element "div" nil
                      (element "h3" nil (make-cell-text part))
                      (and (is-there row)
                           (element "p" '(:class "on")
                                    "For "
                                    (keep-names-whole (field row "works on")))))
             (make-proof-side row))))

(defun make-group (group rows)
  (element "details" (list :class "group" :id (make-group-anchor group) :open t)
           (element "summary" nil
                    (element "h2" nil group)
                    (element "span" nil (tally-parts rows)))
           (join-lines (mapcar #'make-part rows))))

(defun make-part-list ()
  (join-lines (loop for (group . rows) in (group-parts)
                    collect (make-group group rows))))

(defun count-parts (&optional (kind "all"))
  (format nil "~d" (count-if (lambda (row) (is-kind row kind)) (list-parts))))

(defun list-journal-proofs ()
  (join-texts " " (loop for row in (list-parts)
                        when (starts-with "Journals" (field row "part"))
                          collect (field row "proven by"))))

(defun make-figure ()
  "The count of simulated power cuts, if the row on journals gives it with 0 wrong."
  (or (register-groups-bind (count)
          ("([\\d,]+) cuts and [\\d,]+ histories, 0 wrong" (list-journal-proofs))
        (element "a" '(:class "figure" :href "#journals")
                 (element "b" nil count)
                 (element "span" nil
                          "simulated power cuts during a flash write or erase, 0 wrong")))
      ""))
