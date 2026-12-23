;;;; The platforms of the benchmarks, with the flags and the emulator of each. The variable GNAT
;;;; of the shell names the folder of the GNAT toolchains for bare boards.

(defpackage #:ves-website/bench/platforms
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/files #:locate)
  (:import-from #:ves-website/builder/json #:field #:read-json)
  (:import-from #:ves-website/builder/texts #:replace-text)
  (:export #:*platforms* #:find-platform #:is-avr #:is-board #:is-this-machine
           #:platform-ada-tools #:platform-c-tools #:platform-clang #:platform-defines
           #:platform-flags #:platform-machine #:platform-memory #:platform-name #:platform-rust
           #:platform-rust-cpu #:platform-ves))

(in-package #:ves-website/bench/platforms)

;; The memory of a board is where its code starts, where its data starts and where its stack ends.
(defstruct platform
  name ves rust rust-cpu clang c-tools ada-tools flags machine memory defines)

(defun find-gnat ()
  (or (uiop:getenv "GNAT") "gnat"))

(defun read-platform (row)
  (make-platform :name (field row "name")
                 :ves (field row "ves")
                 :rust (field row "rust")
                 :rust-cpu (field row "rust_cpu")
                 :clang (field row "clang")
                 :c-tools (field row "c_tools")
                 :ada-tools (replace-text (field row "ada_tools") "GNAT" (find-gnat))
                 :flags (field row "flags")
                 :machine (field row "machine")
                 :memory (field row "memory")
                 :defines (field row "defines")))

(defparameter *platforms* (mapcar #'read-platform (read-json (locate "bench/platforms.json"))))

(defun find-platform (name)
  (or (find name *platforms* :key #'platform-name :test #'string=)
      (error "no platform has the name ~a" name)))

(defun is-avr (platform)
  (string= (platform-rust platform) "avr-none"))

(defun is-board (platform)
  "Whether the program runs with no system under it."
  (and (platform-memory platform) t))

(defun is-this-machine (platform)
  (null (platform-machine platform)))
