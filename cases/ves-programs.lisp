;;;; Builds the programs in Ves and reads what the build says about them.

(defpackage #:ves-website/cases/ves-programs
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:register-groups-bind #:scan)
  (:import-from #:ves-website/builder/common/files #:read-text)
  (:import-from #:ves-website/builder/common/json #:make-object)
  (:import-from #:ves-website/builder/common/texts #:holds #:split-lines)
  (:import-from #:ves-website/cases/machine-code #:read-loop-code)
  (:import-from #:ves-website/tools/running/commands #:run-command #:run-or-stop)
  (:import-from #:ves-website/tools/running/ves-projects
                #:*linux-build* #:find-compiler #:run-project #:write-project)
  (:export #:record-program))

(in-package #:ves-website/cases/ves-programs)

(defparameter *correct-programs* '("fix" "patterns" "registers" "instructions"))

(defparameter *report-numbers*
  '(("flash" . "(\\d+) of \\d+ bytes of flash") ("longest" . "on input \\w+: (\\d+) cycles")
    ("stack" . "(\\d+) bytes in all")))

(defun find-build (source)
  "The project of a case, or the one for this computer."
  (let ((own-build (merge-pathnames "build.ves" source)))
    (if (probe-file own-build)
        (read-text own-build)
        *linux-build*)))

(defun read-report-number (pattern report)
  (register-groups-bind (number) (pattern report)
    (parse-integer number)))

(defun read-report (folder)
  "What the build knows about the size, the stack and the longest wait of a program."
  (let ((report (run-or-stop (list (find-compiler) "report" folder))))
    (apply #'make-object
           (loop for (name . pattern) in *report-numbers*
                 collect name
                 collect (read-report-number pattern report)))))

(defun keep-statements (message)
  "The lines of a message without the source, the help and the counts of the build."
  (remove-if (lambda (line)
               (or (string= line "")
                   (scan "^(?:\\s|help:|\\d+ functions of|Made )" line)))
             (split-lines message)))

(defun check-verdict (source is-built message)
  "Stops when a corrected program fails to build, or when a bug gets through."
  (let ((is-correct (member (pathname-name source) *correct-programs* :test #'string=)))
    (unless (eq is-built (and is-correct t))
      (error "~a: ~a" source message))))

(defun add-results (record source folder)
  "What a corrected program did, where the pages show it."
  (let ((name (pathname-name source))
        (text (read-text source)))
    (when (string= name "instructions")
      (multiple-value-bind (lines size)
          (read-loop-code (merge-pathnames "build/program" folder) "smlad")
        (setf (gethash "machine" record) lines
              (gethash "bytes" record) size)))

    (when (and (string= name "fix") (holds "Linux::exit" text))
      (setf (gethash "output" record)
            (string-trim '(#\Space #\Newline) (run-project folder))))

    (when (and (string= name "fix") (holds "deadline" text))
      (setf (gethash "report" record) (read-report folder)))))

(defun record-program (source work-folder)
  "What the build said about one program, and what a corrected one did."
  (let ((folder (uiop:ensure-directory-pathname
                 (merge-pathnames (pathname-name source) work-folder))))
    (write-project folder (find-build source) (list (cons "main.ves" (read-text source))))

    (multiple-value-bind (message code) (run-command (list (find-compiler) "build" folder))
      (check-verdict source (zerop code) message)

      (let ((record (make-object "code" code)))
        (when (zerop code)
          (add-results record source folder))

        (setf (gethash "says" record) (coerce (keep-statements message) 'vector))

        record))))
