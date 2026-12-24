;;;; Runs the images of the benchmarks, each on the machine or the emulator of its platform. The
;;;; shell names the counting tools: COUNTER, CYCLES and STEP. LIMIT holds the seconds that an
;;;; emulator may run.

(defpackage #:ves-website/bench/build/machines
  (:use #:common-lisp)
  (:import-from #:ves-website/bench/build/platforms
                #:is-avr #:is-board #:platform-machine #:platform-rust-cpu)
  (:import-from #:ves-website/builder/common/texts #:split-words)
  (:import-from #:ves-website/tools/running/commands #:run-or-stop #:write-word)
  (:export #:run-by-steps #:run-in-avr-simulator #:run-in-emulator))

(in-package #:ves-website/bench/build/machines)

(defparameter *digits* 8)
(defparameter *seconds-for-steps* 900)
(defparameter *pause* 0.01)

;; The time of a board follows its instructions, so each run waits as long for the serial port.
(defparameter *steady-clock* '("-icount" "shift=0"))

(defun find-limit ()
  (or (uiop:getenv "LIMIT") "10"))

(defun list-board-options (platform note)
  (append *steady-clock*
          (and note
               (list "-plugin" (format nil "~a,out=~a" (uiop:getenv "COUNTER") (write-word note))))
          (list (if (is-avr platform) "-bios" "-kernel"))))

(defun make-emulator-command (platform image note)
  (append (list "timeout" (find-limit))
          (platform-machine platform)
          (and (is-board platform) (list-board-options platform note))
          (list (write-word image))))

(defun start-machine (words)
  (sb-ext:run-program (first words)
                      (rest words)
                      :search t
                      :wait nil
                      :input nil
                      :output :stream
                      :error :output))

(defun read-digits (process)
  (let* ((letters (make-string *digits* :initial-element #\Space))
         (count (read-sequence letters (sb-ext:process-output process))))
    (string-trim '(#\Space #\Newline #\Return) (subseq letters 0 count))))

(defun wait-for-note (process note)
  (loop while (and (sb-ext:process-alive-p process) (not (probe-file note)))
        do (sleep *pause*)))

(defun stop-machine (process)
  "The program timeout passes the signal on to the emulator."
  (when (sb-ext:process-alive-p process)
    (sb-ext:process-kill process sb-unix:sigterm))

  (sb-ext:process-wait process)
  (sb-ext:process-close process))

(defun run-in-emulator (platform image &optional note)
  "Gives the digits an image prints, and waits for the count if there is a note for it."
  (let ((process (start-machine (make-emulator-command platform image note))))
    (unwind-protect
         (prog1 (read-digits process)
           (when note
             (wait-for-note process note)))
      (stop-machine process))))

(defun run-in-avr-simulator (platform image)
  "Gives the digits and the cycles that the chip itself would count."
  (destructuring-bind (digits cycles)
      (split-words (run-or-stop (list (uiop:getenv "CYCLES") (platform-rust-cpu platform) image)))
    (values digits (parse-integer cycles))))

(defun run-by-steps (words)
  "Runs a program of this machine one instruction at a time, and gives its words and their count."
  (let ((lines (split-words (run-or-stop (cons (uiop:getenv "STEP") words)
                                         :seconds *seconds-for-steps*))))
    (values (first lines) (parse-integer (second lines)))))
