;;;; Reads the machine code of a part of an Arm program.

(defpackage #:ves-website/cases/machine-code
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all #:scan #:split)
  (:import-from #:ves-website/builder/texts
                #:cut-end #:cut-start #:split-at-first #:split-lines)
  (:import-from #:ves-website/tools/commands #:run-or-stop)
  (:export #:read-machine-code))

(in-package #:ves-website/cases/machine-code)

(defstruct instruction
  address name operands)

(defun read-instruction (line)
  "NIL for a line that is no instruction. Tabs stand between the address, the bytes and the rest."
  (let ((cells (split "\\t" line)))
    (when (>= (length cells) 3)
      (make-instruction :address (string-trim " :" (first cells))
                        :name (string-trim " " (third cells))
                        :operands (or (fourth cells) "")))))

(defun read-instructions (program)
  (let ((dump (run-or-stop (list "arm-none-eabi-objdump" "-b" "binary" "-m" "arm"
                                 "-M" "force-thumb" "-D" program))))
    (remove nil (mapcar #'read-instruction (split-lines dump)))))

(defun find-jump-target (instruction)
  "The address that an instruction jumps to, or NIL. A call comes back, so it is no jump."
  (let ((operands (instruction-operands instruction)))
    (when (and (scan "^b(?!l|kpt|fi|ic)" (instruction-name instruction))
               (scan "^0x" operands))
      (cut-start "0x" operands))))

(defun read-block (instructions start-address)
  "The instructions from an address up to the next one that something jumps to."
  (let* ((targets (remove nil (mapcar #'find-jump-target instructions)))
         (block (member start-address instructions
                        :key #'instruction-address
                        :test #'string=))
         (end (position-if (lambda (instruction)
                             (member (instruction-address instruction) targets :test #'string=))
                           block
                           :start 1)))
    (subseq block 0 end)))

(defun shorten-operands (operands addresses)
  "A jump to an address of the part goes to the label loop."
  (regex-replace-all "0x([0-9a-f]+)$"
                     (string-trim " " (split-at-first "@" operands))
                     (lambda (target address)
                       (if (member address addresses :test #'string=) "loop" target))
                     :simple-calls t))

(defun format-instruction (instruction addresses)
  (let ((name (cut-end ".n" (cut-end ".w" (instruction-name instruction))))
        (operands (shorten-operands (instruction-operands instruction) addresses)))
    (string-right-trim " " (format nil "~6a ~a" name operands))))

(defun format-part (part)
  "The code lines of a part, with a label in front of the address that it jumps back to."
  (let ((addresses (mapcar #'instruction-address part))
        (targets (mapcar #'find-jump-target part)))
    (loop for instruction in part
          when (member (instruction-address instruction) targets :test #'equal)
            collect "loop:"
          collect (format-instruction instruction addresses))))

(defun read-machine-code (program first-name jump-name)
  "The instructions from the first one of a name to the next jump, and those it jumps to."
  (flet ((find-name (name instructions)
           (member name instructions :key #'instruction-name :test #'string=)))
    (let* ((instructions (read-instructions program))
           (part (find-name first-name instructions))
           (jump (find-name jump-name part)))
      (format-part (append (ldiff part jump)
                           (read-block instructions (find-jump-target (first jump))))))))
