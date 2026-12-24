;;;; Builds and runs the bugs in C, C++, Rust and Ada.

(defpackage #:ves-website/cases/other-languages
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text)
  (:import-from #:ves-website/builder/common/json #:make-object)
  (:import-from #:ves-website/builder/common/texts #:holds #:replace-text)
  (:import-from #:ves-website/tools/running/commands #:run-command)
  (:export #:*endings* #:record-bug))

(in-package #:ves-website/cases/other-languages)

(defparameter *endings* '("c" "cpp" "rs" "adb"))
(defparameter *warnings* '("-Wall" "-Wextra" "-Wconversion"))

;; The codes of a program that wrote outside its memory, and of one that gave up.
(defparameter *segmentation-fault* 139)
(defparameter *crashes* '(139 134))

(defun find-case-name (source)
  (first (last (pathname-directory source))))

(defun is-for-chip (source)
  (holds "usart.h" (read-text source)))

(defun choose-c-compiler (source)
  "The code for a chip is compiled and never linked."
  (if (is-for-chip source)
      `("arm-none-eabi-gcc" "-mcpu=cortex-m4" "-mthumb" "-c" "-O2" ,@*warnings*)
      `("gcc" "-O2" ,@*warnings*)))

(defun choose-cpp-compiler (source)
  `("g++" "-std=c++20" "-O2" ,@*warnings*
          ,@(and (string= (find-case-name source) "chip") '("-c"))))

(defun choose-ada-compiler (source)
  (list "gnatmake" "-q" "-gnat2022" "-gnatwa" "-O2"
        (format nil "-I~a" (uiop:native-namestring (uiop:pathname-directory-pathname source)))))

(defun choose-compiler (source)
  "The compiler with its flags."
  (let ((ending (pathname-type source)))
    (cond ((string= ending "c") (choose-c-compiler source))
          ((string= ending "cpp") (choose-cpp-compiler source))
          ((string= ending "rs") '("rustc" "--edition" "2024" "-C" "opt-level=2"))
          (t (choose-ada-compiler source)))))

(defun judge-run (warnings code output)
  (cond ((holds "light off" output) "Cleans up")
        ((holds "ready: yes" output) "Gets it right")
        ((member code *crashes*) "Crashes")
        ((not (member code '(0 nil))) "Stops as it runs")
        ((string/= warnings "") "Warns")
        (t "Builds")))

(defun tidy-output (output)
  "The words of a tool, with the folder of the cases by its name alone."
  (string-trim '(#\Space #\Newline)
               (replace-text output (uiop:native-namestring (locate "cases/")) "cases/")))

(defun write-code (code)
  "A program that a signal ended has the number of the signal below 0."
  (cond ((null code) 'null)
        ((> code 128) (- 128 code))
        (t code)))

(defun run-bug (program source)
  "Gives what the program printed and its exit code."
  (let ((seconds (if (string= (find-case-name source) "thruster") 5 30)))
    (multiple-value-bind (output code)
        (run-command (list "stdbuf" "-oL" program) :seconds seconds)
      (values (if (eql code *segmentation-fault*) "Segmentation fault" (tidy-output output))
              code))))

(defun record-run (program source warnings)
  (multiple-value-bind (output code) (run-bug program source)
    (make-object "code" (write-code code)
                 "output" output
                 "verdict" (judge-run warnings code output)
                 "warnings" warnings)))

(defun record-bug (source work-folder)
  "What the compiler said about one program and what the program did."
  (let ((program (merge-pathnames (uiop:strcat "bug" (pathname-type source)) work-folder))
        (compiler (choose-compiler source)))
    (multiple-value-bind (output code)
        (run-command (append compiler (list "-o" program source)) :folder work-folder)
      (let ((warnings (tidy-output output)))
        (cond ((/= code 0)
               (make-object "verdict" "Won't build" "warnings" warnings))

              ((member "-c" compiler :test #'string=)
               (make-object "verdict" (judge-run warnings 0 "") "warnings" warnings))

              (t
               (record-run program source warnings)))))))
