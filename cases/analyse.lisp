;;;; Runs three checkers of C on each bug and prints their warnings.

(defpackage #:ves-website/cases/analyse
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/matches #:find-matches #:found-groups)
  (:import-from #:ves-website/tools/running/commands #:run-command)
  (:export #:main))

(in-package #:ves-website/cases/analyse)

;; The name of a checker, its words in front of the file and those behind it.
(defparameter *checkers*
  '(("GCC -fanalyzer" ("gcc" "-std=c11" "-O2" "-fanalyzer" "-c" "-o" "/dev/null") ())
    ("Clang's analyzer" ("clang" "--analyze" "-std=c11" "-o" "/dev/null") ())
    ("clang-tidy" ("clang-tidy" "--quiet" "--checks=-*,bugprone-*,cert-*,misc-*")
     ("--" "-std=c11"))))

(defun find-warnings (words source last-words)
  "Each warning once, as a list of its line and its text."
  (let ((output (run-command (append words (list source) last-words))))
    (remove-duplicates (mapcar #'found-groups
                               (find-matches ":(\\d+):\\d+: warning: (.*)" output))
                       :test #'equal
                       :from-end t)))

(defun print-warnings (source)
  (loop with case-name = (first (last (pathname-directory source)))
        for (checker words last-words) in *checkers*
        do (loop for (line warning) in (find-warnings words source last-words)
                 do (format t "~a, line ~a, ~a: ~a~%" case-name line checker warning))))

(defun main (words)
  (declare (ignore words))
  (mapc #'print-warnings (directory (locate "cases/*/bug.c")))

  t)
