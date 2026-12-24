;;;; The numbers that the programs turn into text and back, and the files that hold them.
;;;; inputs.json has two sets: any numbers at all, and short ones.

(defpackage #:ves-website/bench/number_text/inputs
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate #:write-text)
  (:import-from #:ves-website/builder/common/json
                #:field #:list-pairs #:make-object #:quote-json #:read-json)
  (:export #:make-ves-inputs #:read-inputs #:take-first-inputs #:write-inputs))

(in-package #:ves-website/bench/number_text/inputs)

;; The names of the numbers and of their texts, the type in C with the ending of its numbers, the
;; type in Rust and the type in Ves.
(defstruct (kind (:constructor make-kind (name texts c-type c-ending rust-type ves-type)))
  name texts c-type c-ending rust-type ves-type)

(defparameter *kinds*
  (list (make-kind "singles" "single_texts" "uint32_t" "u" "u32" "Single")
        (make-kind "doubles" "double_texts" "uint64_t" "ull" "u64" "Double")
        (make-kind "wholes" "whole_texts" "uint64_t" "ull" "u64" "u64")))

(defun read-inputs (set-name)
  (field (read-json (locate "bench/number_text/inputs.json")) set-name))

(defun take-first-inputs (inputs)
  "The inputs with one number of each kind."
  (apply #'make-object
         (loop for (name . numbers) in (list-pairs inputs)
               collect name
               collect (list (first numbers)))))

(defun format-rows (cells)
  (format nil "~{    ~a,~%~}" cells))

(defun make-c-lists (inputs kind)
  (let ((numbers (loop for number in (field inputs (kind-name kind))
                       collect (format nil "~d~a" number (kind-c-ending kind))))
        (texts (mapcar #'quote-json (field inputs (kind-texts kind)))))
    (format nil "static const ~a ~a[] = {~%~a};~%static const char *const ~a[] = {~%~a};~%"
            (kind-c-type kind)
            (kind-name kind)
            (format-rows numbers)
            (kind-texts kind)
            (format-rows texts))))

(defun make-rust-list (name type cells)
  (format nil "static ~:@(~a~): [~a; ~d] = [~%~a];~%"
          name type (length cells) (format-rows cells)))

(defun make-rust-lists (inputs kind)
  (uiop:strcat (make-rust-list (kind-name kind)
                               (kind-rust-type kind)
                               (field inputs (kind-name kind)))
               (make-rust-list (kind-texts kind)
                               "&str"
                               (mapcar #'quote-json (field inputs (kind-texts kind))))))

(defun write-inputs (folder inputs)
  "The files that the programs in C, C++ and Rust include."
  (write-text (merge-pathnames "inputs.h" folder)
              (format nil "#include <stdint.h>~%~{~a~}"
                      (loop for kind in *kinds*
                            collect (make-c-lists inputs kind))))

  (write-text (merge-pathnames "inputs.rs" folder)
              (format nil "~{~a~}"
                      (loop for kind in *kinds*
                            collect (make-rust-lists inputs kind)))))

(defun make-ves-list (inputs kind)
  (let ((numbers (field inputs (kind-name kind))))
    (format nil "~a: [~a; ~d] = [~%~{        ~d,~%~}    ]"
            (kind-name kind) (kind-ves-type kind) (length numbers) numbers)))

(defun make-ves-inputs (inputs count is-shown)
  "The module with the numbers, how many of them count, and whether the results are printed."
  (let ((declarations (append (list (format nil "last: u8 = ~d" (1- count))
                                    (format nil "shown: bool = ~:[false~;true~]" is-shown)
                                    (format nil "type Place: u8 ? 0..~d"
                                            (1- (length (field inputs "wholes"))))
                                    "type Single: u32 ? 0..0x7F7F_FFFF"
                                    "type Double: u64 ? 0..0x7FEF_FFFF_FFFF_FFFF")
                              (loop for kind in *kinds*
                                    collect (make-ves-list inputs kind)))))
    (format nil "module Inputs {~%~{    ~a $ {~%        public~%    }~%~%~}}~%" declarations)))
