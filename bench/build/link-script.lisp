;;;; Writes the scripts by which the linker lays out the programs in C, C++, Rust and Ada.

(defpackage #:ves-website/bench/build/link-script
  (:use #:common-lisp)
  (:import-from #:ves-website/bench/build/platforms #:is-avr #:is-board #:platform-memory)
  (:import-from #:ves-website/bench/build/templates #:fill-template)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text)
  (:export #:make-link-script))

(in-package #:ves-website/bench/build/link-script)

(defparameter *linux-script* (read-text (locate "bench/start/linux.ld")))
(defparameter *board-script* (read-text (locate "bench/start/board.ld")))
(defparameter *constants* "*(.rodata .rodata.* .srodata .srodata.*)")

(defun write-address (address)
  (format nil "0x~(~x~)" address))

(defun make-board-script (platform)
  "An AVR reads constants from its data memory, so there they stand with the data."
  (destructuring-bind (code-start data-start stack-top) (platform-memory platform)
    (fill-template *board-script*
                   (list :code-start (write-address code-start)
                         :data-start (write-address data-start)
                         :stack-top (write-address stack-top)
                         :code-constants (if (is-avr platform) "" *constants*)
                         :data-constants (if (is-avr platform) *constants* "")))))

(defun make-link-script (platform)
  (if (is-board platform)
      (make-board-script platform)
      *linux-script*))
