;;;; Reads how much room a program takes.

(defpackage #:ves-website/bench/build/image-size
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:read-bytes)
  (:export #:read-loaded-size))

(in-package #:ves-website/bench/build/image-size)

(defparameter *elf-mark* #(127 69 76 70))
(defparameter *loaded* 1)

;; Where an ELF file of one width keeps the fields that lead to its segments, in bytes.
(defstruct layout
  word-size table entry-size segment-size)

(defparameter *narrow* (make-layout :word-size 4 :table 28 :entry-size 42 :segment-size 16))
(defparameter *wide* (make-layout :word-size 8 :table 32 :entry-size 54 :segment-size 32))

(defun read-number (bytes place size)
  "A whole number whose lowest byte comes first."
  (loop for i below size
        sum (ash (aref bytes (+ place i)) (* 8 i))))

(defun add-segments (bytes layout)
  (let ((table (read-number bytes (layout-table layout) (layout-word-size layout)))
        (entry-size (read-number bytes (layout-entry-size layout) 2))
        (entry-count (read-number bytes (+ (layout-entry-size layout) 2) 2)))
    (loop for i below entry-count
          for entry = (+ table (* i entry-size))
          when (= (read-number bytes entry 4) *loaded*)
            sum (read-number bytes
                             (+ entry (layout-segment-size layout))
                             (layout-word-size layout)))))

(defun read-loaded-size (path)
  "The bytes a loader copies: every loaded segment of an ELF file, or the whole flat file."
  (let ((bytes (read-bytes path)))
    (if (and (> (length bytes) 4) (equalp (subseq bytes 0 4) *elf-mark*))
        (add-segments bytes (if (= (aref bytes 4) 2) *wide* *narrow*))
        (length bytes))))
