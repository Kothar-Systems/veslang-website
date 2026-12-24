;;;; The places where a pattern fits a text, and the text between them.

(defpackage #:ves-website/builder/common/matches
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:do-scans)
  (:export #:find-matches #:found-end #:found-groups #:found-start #:found-text
           #:split-around #:split-at-matches))

(in-package #:ves-website/builder/common/matches)

(defstruct found
  text start end groups)

(defun read-groups (text starts ends)
  "The text of each group, or NIL for a group that took no part."
  (map 'list
       (lambda (start end)
         (and start (subseq text start end)))
       starts
       ends))

(defun find-matches (pattern text)
  (let ((matches '()))
    (do-scans (start end group-starts group-ends pattern text)
      (push (make-found :text (subseq text start end)
                        :start start
                        :end end
                        :groups (read-groups text group-starts group-ends))
            matches))

    (nreverse matches)))

(defun split-at-matches (pattern text)
  "Gives the texts before, between and behind the matches, and the matches as a second value."
  (let* ((matches (find-matches pattern text))
         (starts (cons 0 (mapcar #'found-end matches)))
         (ends (append (mapcar #'found-start matches) (list (length text)))))
    (values (mapcar (lambda (start end) (subseq text start end)) starts ends)
            matches)))

(defun split-around (pattern text)
  "Every piece of the text in its order, those that match and those between, without empty ones."
  (multiple-value-bind (texts matches) (split-at-matches pattern text)
    (let ((pieces (loop for text-between in texts
                        for match in (append matches '(nil))
                        collect text-between
                        when match
                          collect (found-text match))))
      (remove "" pieces :test #'string=))))
