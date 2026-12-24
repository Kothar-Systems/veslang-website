;;;; Builds the programs that turn numbers into text and back, in Ves, C, C++ and Rust.

(defpackage #:ves-website/bench/number_text/programs
  (:use #:common-lisp)
  (:import-from #:ves-website/bench/build/projects #:build-target-project #:fill-program)
  (:import-from #:ves-website/bench/number_text/inputs #:make-ves-inputs)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text #:write-text)
  (:import-from #:ves-website/builder/common/texts #:replace-text)
  (:import-from #:ves-website/tools/running/commands #:run-or-stop #:write-word)
  (:export #:*languages* #:build-text-program #:find-write-job))

(in-package #:ves-website/bench/number_text/programs)

(defparameter *languages* '("Ves" "C" "C++" "Rust"))

(defparameter *arm-flags*
  '("-O2" "-ffunction-sections" "-fdata-sections" "-mcpu=cortex-m4" "-mthumb" "-mfloat-abi=hard"
    "-mfpu=fpv4-sp-d16" "-w"))

(defparameter *link-flags*
  '("--specs=rdimon.specs" "-Wl,--gc-sections" "-Wl,-Ttext-segment=0x100000"))

(defparameter *cpp-compiler*
  '("arm-none-eabi-g++" "-std=c++20" "-fno-exceptions" "-fno-rtti"))

(defparameter *rust-flags*
  '("--edition=2021" "--target=thumbv7em-none-eabi" "-Copt-level=3" "-Cpanic=abort"
    "-Ctarget-cpu=cortex-m4" "-Awarnings"))

;; The jobs by number: 0 is an empty loop, 1 to 3 write text, 4 to 6 read it and 7 does all six.
(defparameter *write-calls*
  '((1 . "NumberText::from_f32(bits(Inputs::singles[index], f32))")
    (2 . "NumberText::from_f64(bits(Inputs::doubles[index], f64))")
    (3 . "NumberText::from_u64(Inputs::wholes[index])")))

(defparameter *whole-calls* '((0 . "index as u64") (7 . "all_six(index)")))

;; The function that reads, the type of its bits, and the job that writes the text it reads.
(defparameter *read-calls* '((4 "to_f32" "u32" 1) (5 "to_f64" "u64" 2) (6 "to_u64" "u64" 3)))

(defun find-write-job (job)
  "The job that writes what this one reads, or NIL for one that reads nothing."
  (fourth (assoc job *read-calls*)))

(defun name-program (language job count is-shown)
  (format nil "~a-~d-~d-~:[quiet~;shown~]" language job count is-shown))

(defun build-with-gcc (folder language compiler file job count is-shown)
  (let ((program (merge-pathnames (name-program language job count is-shown) folder)))
    (run-or-stop (append compiler
                         *arm-flags*
                         (list (format nil "-DJOB=~d" job) (format nil "-DCOUNT=~d" count))
                         (and is-shown '("-DSHOW"))
                         (list "-I" folder (locate "bench/number_text/" file))
                         *link-flags*
                         (list "-o" program)))

    program))

(defun write-rust-source (folder job count is-shown)
  "The source with the settings behind the line that includes the numbers."
  (let ((include-line (format nil "include!(\"inputs.rs\");~%"))
        (settings (format nil "const JOB: u8 = ~d;~%const COUNT: usize = ~d;~%~
                               const SHOW: bool = ~:[false~;true~];~%"
                          job count is-shown)))
    (write-text (merge-pathnames "main.rs" folder)
                (replace-text (read-text (locate "bench/number_text/main.rs"))
                              include-line
                              (uiop:strcat include-line settings)))))

(defun build-rust (folder job count is-shown)
  (let ((source (write-rust-source folder job count is-shown))
        (program (merge-pathnames (name-program "rust" job count is-shown) folder))
        (short-paths (format nil "~a=" (write-word folder))))
    (run-or-stop (append '("rustc")
                         *rust-flags*
                         (list "--remap-path-prefix" short-paths source "-o" program)))

    program))

(defun make-read-call (job)
  (destructuring-bind (function type write-job) (rest (assoc job *read-calls*))
    (format nil "bits(or_zero(NumberText::~a(~a)), ~a)"
            function
            (cdr (assoc write-job *write-calls*))
            type)))

(defun choose-ves-code (job)
  "The call of a job, the line it prints, and the number that goes into the sum."
  (let ((write-call (cdr (assoc job *write-calls*))))
    (if write-call
        (list "CALL" write-call "LINE" "value" "USED" "length(value)")
        (list "CALL" (or (cdr (assoc job *whole-calls*)) (make-read-call job))
              "LINE" "NumberText::from_u64(value)"
              "USED" "wrap(value, u32)"))))

(defun build-ves (folder inputs job count is-shown)
  (let ((source (fill-program (locate "bench/number_text/six.ves") (choose-ves-code job)))
        (name (uiop:strcat (name-program "ves" job count is-shown) "/")))
    (build-target-project (merge-pathnames name folder)
                          "LinuxThumb"
                          (list (cons "inputs.ves" (make-ves-inputs inputs count is-shown))
                                (cons "main.ves" source)))))

(defun build-text-program (language folder inputs job count is-shown)
  "The folder holds the numbers for C, C++ and Rust."
  (cond ((string= language "Ves") (build-ves folder inputs job count is-shown))
        ((string= language "Rust") (build-rust folder job count is-shown))
        ((string= language "C")
         (build-with-gcc folder "c" '("arm-none-eabi-gcc") "main.c" job count is-shown))
        (t (build-with-gcc folder "cpp" *cpp-compiler* "main.cpp" job count is-shown))))
