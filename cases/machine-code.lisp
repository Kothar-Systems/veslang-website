;;;; Reads the machine code around one loop of an Arm program.

(defpackage #:ves-website/cases/machine-code
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all #:scan #:split)
  (:import-from #:ves-website/builder/common/texts
                #:cut-end #:cut-start #:split-at-first #:split-lines)
  (:import-from #:ves-website/tools/running/commands #:run-or-stop)
  (:export #:read-loop-code))

(in-package #:ves-website/cases/machine-code)

(defstruct instruction
  address size name operands)

(defun count-hex-bytes (text)
  (floor (count-if-not (lambda (letter) (char= letter #\Space)) text) 2))

(defun read-instruction (line)
  "NIL for a line that is no instruction. Tabs stand between the address, the bytes and the rest."
  (let ((cells (split "\\t" line)))
    (when (>= (length cells) 3)
      (make-instruction :address (string-trim " :" (first cells))
                        :size (count-hex-bytes (second cells))
                        :name (string-trim " " (third cells))
                        :operands (or (fourth cells) "")))))

(defun read-instructions (program)
  (let ((dump (run-or-stop (list "arm-none-eabi-objdump" "-b" "binary" "-m" "arm"
                                 "-M" "force-thumb" "-D" program))))
    (coerce (remove nil (mapcar #'read-instruction (split-lines dump))) 'vector)))

(defun find-jump-target (instruction)
  "The address that an instruction jumps to, or NIL. A call comes back, so it is no jump."
  (let ((operands (instruction-operands instruction)))
    (when (and (scan "^b(?!l|kpt|fi|ic)" (instruction-name instruction))
               (scan "^0x" operands))
      (cut-start "0x" operands))))

(defun find-place (instructions address)
  (position address instructions :key #'instruction-address :test #'equal))

(defun find-loop (instructions name)
  "The places of the first and the last instruction of the loop that holds this name."
  (let* ((inside (position name instructions :key #'instruction-name :test #'string=))
         (last-place (position-if #'find-jump-target instructions :start inside)))
    (values (find-place instructions (find-jump-target (aref instructions last-place)))
            last-place)))

(defun find-counters (instructions loop-start)
  "The place where the counters of the loop get their first values."
  (loop for place downfrom loop-start
        while (string= (instruction-name (aref instructions (1- place))) "movs")
        finally (return place)))

(defun find-block-end (instructions start)
  "The next place that something jumps to."
  (let ((targets (remove nil (map 'list #'find-jump-target instructions))))
    (position-if (lambda (instruction)
                   (member (instruction-address instruction) targets :test #'string=))
                 instructions
                 :start (1+ start))))

(defun read-part (instructions loop-start loop-end)
  "The loop with its first values, the jump behind it, and the block that this jump goes to."
  (let* ((jump-place (1+ loop-end))
         (jump-target (find-jump-target (aref instructions jump-place)))
         (block-start (if jump-target (find-place instructions jump-target) jump-place)))
    (concatenate 'list
                 (subseq instructions
                         (find-counters instructions loop-start)
                         (if jump-target (1+ jump-place) jump-place))
                 (subseq instructions block-start (find-block-end instructions block-start)))))

(defun list-labels (part loop-address)
  "Pairs of an address of the part and its label. Only the loop is jumped back to."
  (loop for target in (remove nil (mapcar #'find-jump-target part))
        when (find target part :key #'instruction-address :test #'string=)
          collect (cons target (if (string= target loop-address) "loop" "end"))))

(defun shorten-operands (operands labels)
  "A jump goes to a label where the part has one."
  (regex-replace-all "0x([0-9a-f]+)$"
                     (string-trim " " (split-at-first "@" operands))
                     (lambda (target address)
                       (or (cdr (assoc address labels :test #'string=)) target))
                     :simple-calls t))

(defun format-instruction (instruction labels)
  (let ((name (cut-end ".n" (cut-end ".w" (instruction-name instruction))))
        (operands (shorten-operands (instruction-operands instruction) labels)))
    (string-right-trim " " (format nil "~6a ~a" name operands))))

(defun format-part (part labels)
  (loop for instruction in part
        for label = (cdr (assoc (instruction-address instruction) labels :test #'string=))
        when label
          collect (format nil "~a:" label)
        collect (format-instruction instruction labels)))

(defun read-loop-code (program name)
  "The code lines around the loop with this instruction, and their bytes as a second value."
  (let ((instructions (read-instructions program)))
    (multiple-value-bind (loop-start loop-end) (find-loop instructions name)
      (let ((part (read-part instructions loop-start loop-end))
            (loop-address (instruction-address (aref instructions loop-start))))
        (values (format-part part (list-labels part loop-address))
                (reduce #'+ part :key #'instruction-size))))))
