;;;; The source text of the programs that the pages show.

(defpackage #:ves-website/builder/listings/programs
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text)
  (:import-from #:ves-website/builder/common/texts
                #:join-lines #:join-texts #:split-at-first #:split-lines #:trim-line-ends)
  (:export #:read-program))

(in-package #:ves-website/builder/listings/programs)

(defun cut-excerpt (lines span)
  (multiple-value-bind (first-line last-line) (split-at-first "-" span)
    (join-lines (subseq lines
                        (1- (parse-integer first-line))
                        (min (length lines) (parse-integer last-line))))))

(defun read-program (name &optional spans)
  "SPANS picks lines, such as 1-4,9-12. A name with no folder lies in programs/."
  (let* ((path (locate (if (find #\/ name) "" "programs/") name))
         (source (trim-line-ends (read-text path)))
         (lines (split-lines source)))
    (if spans
        (join-texts (format nil "~2%")
                    (mapcar (lambda (span) (cut-excerpt lines span))
                            (uiop:split-string spans :separator ",")))
        source)))
