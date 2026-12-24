;;;; Writes and builds the projects in Ves that the scripts measure, and counts what they run.

(defpackage #:ves-website/bench/build/projects
  (:use #:common-lisp)
  (:import-from #:ves-website/bench/build/templates #:fill-template)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text)
  (:import-from #:ves-website/builder/common/texts #:replace-text)
  (:import-from #:ves-website/tools/running/commands #:run-command #:run-or-stop)
  (:import-from #:ves-website/tools/running/ves-projects #:find-compiler #:write-project)
  (:export #:*arm-emulator* #:build-program #:build-target-project #:count-instructions
           #:count-traced-run #:fill-program #:write-job-project))

(in-package #:ves-website/bench/build/projects)

(defparameter *build* (read-text (locate "bench/start/project.ves")))
(defparameter *arm-emulator* '("qemu-arm" "-cpu" "cortex-m4"))
(defparameter *trace* '("-one-insn-per-tb" "-d" "nochain,exec" "-D"))
(defparameter *seconds-to-run* 120)

(defun fill-program (path words)
  "The source with each mark in capital letters replaced, by a property list of texts."
  (let ((text (read-text path)))
    (loop for (mark code) on words by #'cddr
          do (setf text (replace-text text mark code)))

    text))

(defun write-target-project (folder target files)
  (write-project folder (fill-template *build* (list :target target)) files))

(defun write-job-project (folder target job &optional (main-file "six.ves"))
  "A benchmark job behind one of the main programs in the start folder."
  (write-target-project folder
                        target
                        (list (cons "main.ves" (read-text (locate "bench/start/" main-file)))
                              (cons "job.ves" (read-text (locate "bench/jobs/" job "/six.ves"))))))

(defun build-program (folder)
  (run-or-stop (list (find-compiler) "build" folder))

  (merge-pathnames "build/program" folder))

(defun build-target-project (folder target files)
  (write-target-project folder target files)
  (build-program folder))

(defun count-trace-lines (note)
  "Each traced line is one instruction. The note takes much room, so it goes."
  (let ((count (run-command (list "grep" "-c" "^Trace" note))))
    (delete-file note)

    (parse-integer count)))

(defun count-traced-run (emulator note words)
  "Gives what a program for Linux wrote in the emulator, and the instructions that it ran."
  (let ((output (run-or-stop (append emulator *trace* (list note) words)
                             :seconds *seconds-to-run*)))
    (values output (count-trace-lines note))))

(defun count-instructions (program note)
  (nth-value 1 (count-traced-run *arm-emulator* note (list program))))
