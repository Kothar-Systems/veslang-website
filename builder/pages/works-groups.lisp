;;;; The parts of the compiler and the libraries, grouped by subject.

(defpackage #:ves-website/builder/pages/works-groups
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/json #:field #:read-json)
  (:import-from #:ves-website/builder/common/texts #:starts-with)
  (:export #:*not-there* #:group-parts #:has-gap #:is-there #:list-parts #:read-works-date))

(in-package #:ves-website/builder/pages/works-groups)

(defparameter *works* (read-json (locate "data/works.json")))
(defparameter *other* "Other parts")
(defparameter *not-there* "Not there yet")

;; Each group lists how the names of its parts start.
(defparameter *groups*
  '(("Rules and proofs"
     "Types with rules" "Units and frames" "Single owner" "Generators" "Data from outside"
     "Bits from raw memory")
    ("Reactors and faults"
     "Reactors" "Lost updates" "Deadlines" "Faults and restarts" "Journals" "Pins and devices"
     "Watchdog")
    ("Boards and devices"
     "Startup" "Bare RISC-V" "UART" "DMA with" "Log over USB" "Wheel encoder" "Sensor drivers")
    ("Secrets"
     "Cryptography" "Secrets never" "Secrets are cleared" "`Boot::jump`" "A secret becomes"
     "A raw read")
    ("Numbers"
     "Floats" "Math functions" "Whole number" "Numbers to text" "Random numbers" "Vector loops")
    ("Machine code and limits"
     "Tail recursion" "Calls of C" "`asm` blocks" "`reserve`" "Regions for" "Stack" "Cycles"
     "Bytes" "Energy" "Values the compiler")
    ("The compiler and its tools"
     "`ves check`" "`ves run`" "`ves put`" "`ves show`" "`ves explain`" "`ves new`" "`ves serve`"
     "Grammar" "The compiler" "Refusing wrong" "Right machine code")))

(defun list-parts ()
  (field *works* "rows"))

(defun read-works-date ()
  (field *works* "when"))

(defun is-there (row)
  (string/= (field row "works on") ""))

(defun has-gap (row)
  (string/= (field row "missing") ""))

(defun starts-in-group (row group)
  (some (lambda (start) (starts-with start (field row "part"))) (rest group)))

(defun find-group (row)
  (cond ((not (is-there row)) *not-there*)
        ((first (find-if (lambda (group) (starts-in-group row group)) *groups*)))
        (t *other*)))

(defun pick-group (name)
  "The rows of a group, with the parts that lack nothing first."
  (let ((rows (remove name (list-parts) :key #'find-group :test #'string/=)))
    (append (remove-if #'has-gap rows) (remove-if-not #'has-gap rows))))

(defun group-parts ()
  "Pairs of the name of a group and its rows. Empty groups are left out."
  (loop for name in (append (mapcar #'first *groups*) (list *other* *not-there*))
        for rows = (pick-group name)
        when rows
          collect (cons name rows)))
