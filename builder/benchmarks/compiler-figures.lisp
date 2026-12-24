;;;; How long the compilers take, and how large they and their programs are.

(defpackage #:ves-website/builder/benchmarks/compiler-figures
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/benchmarks/figures #:make-bars)
  (:import-from #:ves-website/builder/benchmarks/results #:read-rows)
  (:import-from #:ves-website/builder/common/json #:field)
  (:import-from #:ves-website/builder/common/numbers #:format-fixed)
  (:export #:format-compiler-megabytes #:format-ves-build-time #:make-build-time-bars
           #:make-compiler-size-bars #:make-hello-size-bars))

(in-package #:ves-website/builder/benchmarks/compiler-figures)

;; Seconds by language and compiler.
(defparameter *build-times* (read-rows "buildtime.json"))

;; Bytes of the compiler, its library and a program that says hello.
(defparameter *sizes* (read-rows "sizes.json"))

(defparameter *timed-builds*
  '(("Ves" "with its checks" "Ves") ("C" "GCC -O2" "C GCC -O2")
    ("C++" "GCC -O2" "C++ GCC -O2") ("Ada" "GNAT -O2" "Ada GNAT -O2")
    ("C" "Clang -O2" "C Clang -O2") ("Rust" "opt-level=3" "Rust opt-level=3")))

(defun format-ves-build-time ()
  (format-fixed (field *build-times* "Ves") 2))

(defun make-build-time-bars ()
  (let ((bars (loop for (language note build) in *timed-builds*
                    collect (list language note (field *build-times* build)))))
    (make-bars (stable-sort bars #'< :key #'third) "s")))

(defun add-compiler-bytes ()
  "The compiler with its whole library."
  (+ (field *sizes* "compiler") (field *sizes* "library")))

(defun format-compiler-megabytes ()
  (format-fixed (/ (add-compiler-bytes) 1000000) 1))

(defun make-compiler-size-bars ()
  (make-bars (list (list "Ves" "with its library" (add-compiler-bytes))
                   '("GCC" "C and C++ for Arm" 74693504)
                   '("Rust" "rustc and LLVM" 372982480))
             "bytes"))

(defun make-hello-size-bars ()
  (make-bars (list (list "Ves" "" (field *sizes* "hello"))
                   '("C" "GCC, static" 676288)
                   '("Ada" "GNAT, static" 1109272)
                   '("Rust" "static" 1119664)
                   '("C++" "GCC, static" 1799368))
             "bytes"))
