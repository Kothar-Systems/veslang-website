;;;; Compares the reports that the guide prints with those of the compiler.

(defpackage #:ves-website/tools/reports
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:all-matches-as-strings #:register-groups-bind)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text)
  (:import-from #:ves-website/builder/common/matches #:find-matches #:found-groups)
  (:import-from #:ves-website/builder/common/texts #:holds #:replace-text #:split-lines)
  (:import-from #:ves-website/builder/guide/sources #:locate-chapter)
  (:import-from #:ves-website/builder/listings/programs #:read-program)
  (:import-from #:ves-website/tools/running/commands #:run-or-stop #:with-work-folder)
  (:import-from #:ves-website/tools/running/ves-projects #:find-compiler #:write-project)
  (:export #:main))

(in-package #:ves-website/tools/reports)

(defparameter *function-line*
  "(?m)^ +(\\d+) +(\\d+)  \\w+ +(\\d+|unknown)(?:  (proven|untested))? +(\\S.*)$")

(defun read-chapter (name)
  (read-text (locate-chapter name)))

(defun read-blinky ()
  "The listing of the guide with a deadline that it can keep."
  (register-groups-bind (listing)
      ("(?sm)^```ves stop=V0427:\\d+\\n(.*?)^```$" (read-chapter "reactors"))
    (replace-text listing "deadline 1us" "deadline 500us")))

(defun write-report (source)
  (with-work-folder (folder)
    (write-project folder
                   (read-text (locate "cases/chip/build.ves"))
                   (list (cons "main.ves" source)))

    (run-or-stop (list (find-compiler) "report" folder))))

(defun make-table-row (function)
  "A function of the report as the guide writes it into a table."
  (destructuring-bind (bytes stack cycles proof name) function
    (format nil "| ~a | ~a | ~a | ~a~@[, ~a~] |"
            (if (holds " schedule" name) name (format nil "`~a`" name))
            bytes
            stack
            cycles
            proof)))

(defun read-printed-report (chapter)
  (register-groups-bind (report)
      ("(?sm)^```text\\n((?:Memory|Deadlines).*?)^```$" (read-chapter chapter))
    (split-lines report)))

(defun find-stale-lines (chapter report)
  "The lines of the printed report and of its table that the compiler does not say."
  (let ((report-lines (split-lines report))
        (table-rows (loop for match in (find-matches *function-line* report)
                          collect (make-table-row (found-groups match))))
        (printed-rows (all-matches-as-strings "(?m)^\\| .* \\| \\d+ \\| \\d+ \\| .* \\|$"
                                              (read-chapter chapter))))
    (loop for line in (append (set-difference (read-printed-report chapter) report-lines
                                              :test #'string=)
                              (set-difference printed-rows table-rows :test #'string=))
          collect (format nil "~a.md: ~a" chapter line))))

(defun main (words)
  (declare (ignore words))
  (let ((stale-lines (append (find-stale-lines "proofs"
                                               (write-report (read-program "console.ves")))
                             (find-stale-lines "reactors" (write-report (read-blinky))))))
    (format t "~:[both reports are as the compiler prints them~%~;~:*~{~a~%~}~]" stale-lines)

    (null stale-lines)))
