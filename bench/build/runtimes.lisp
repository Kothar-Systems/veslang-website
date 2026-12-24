;;;; Makes the parts of Ada and Rust that their toolchains lack for some boards.

(defpackage #:ves-website/bench/build/runtimes
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text #:write-text)
  (:import-from #:ves-website/builder/common/texts #:replace-text)
  (:import-from #:ves-website/tools/running/commands #:run-or-stop)
  (:export #:build-rust-cores #:find-ada-runtime #:find-system-root #:write-ada-runtimes))

(in-package #:ves-website/bench/build/runtimes)

(defparameter *ada-specs* '("system.ads" "interfac.ads" "ada.ads"))
(defparameter *avr-cpus* '("atmega328p" "atmega2560"))
(defparameter *seconds-to-build* 600)

(defun find-gnat-runtime ()
  "The runtime of the Cortex-M0."
  (uiop:ensure-directory-pathname
   (format nil "~a/arm-elf/arm-eabi/lib/gnat/light-cortex-m0/gnat" (uiop:getenv "GNAT"))))

(defun read-spec (name)
  (uiop:read-file-string (merge-pathnames name (find-gnat-runtime)) :external-format :latin-1))

(defun find-ada-runtime (work-folder is-avr)
  (merge-pathnames (if is-avr "rts-avr/" "rts/") work-folder))

(defun write-ada-runtime (folder memory-size)
  "The three package specs every program needs. An AVR has less memory than its words can name."
  (ensure-directories-exist (merge-pathnames "adalib/" folder))

  (dolist (name *ada-specs*)
    (let ((text (read-spec name)))
      (write-text (merge-pathnames (uiop:strcat "adainclude/" name) folder)
                  (if (and memory-size (string= name "system.ads"))
                      (replace-text text "2 ** Word_Size;" (uiop:strcat memory-size ";"))
                      text)))))

(defun write-ada-runtimes (work-folder)
  (write-ada-runtime (find-ada-runtime work-folder nil) nil)
  (write-ada-runtime (find-ada-runtime work-folder t) "2 ** 16"))

(defun write-empty-crate (folder)
  (write-text (merge-pathnames "Cargo.toml" folder)
              (read-text (locate "bench/start/empty_crate.toml")))
  (write-text (merge-pathnames "src/lib.rs" folder) (format nil "#![no_std]~%")))

(defun find-system-root (work-folder cpu)
  (merge-pathnames (format nil "sysroot-~a/" cpu) work-folder))

(defun compile-core (crate cpu)
  (write-empty-crate crate)

  (run-or-stop (list "env" "RUSTC_BOOTSTRAP=1" (format nil "RUSTFLAGS=-C target-cpu=~a" cpu)
                     "cargo" "build" "--release" "--target" "avr-none" "-Z" "build-std=core")
               :folder crate
               :seconds *seconds-to-build*))

(defun copy-libraries (crate folder)
  (ensure-directories-exist folder)

  (dolist (library (directory (merge-pathnames "target/avr-none/release/**/lib*.r*" crate)))
    (uiop:copy-file library (merge-pathnames (file-namestring library) folder))))

(defun build-rust-core (work-folder cpu)
  "Rust ships no core library for AVR, so build it from the sources of the toolchain.
The rename comes last, so a stopped build leaves no folder that looks whole."
  (let* ((system-root (find-system-root work-folder cpu))
         (crate (merge-pathnames (format nil "core-~a/" cpu) work-folder))
         (unfinished-folder (merge-pathnames "part/" system-root))
         (library-folder (merge-pathnames "lib/rustlib/avr-none/lib/" system-root)))
    (unless (probe-file library-folder)
      (compile-core crate cpu)
      (copy-libraries crate unfinished-folder)

      (ensure-directories-exist (uiop:pathname-parent-directory-pathname library-folder))
      (run-or-stop (list "mv" "-T" unfinished-folder library-folder)))))

(defun build-rust-cores (work-folder)
  (dolist (cpu *avr-cpus*)
    (build-rust-core work-folder cpu)))
