;;;; Judges the answers of angle_of in Ves and in C, counts its instructions, and writes
;;;; bench/numbers/angle_of.json. The word is a folder for the programs.

(defpackage #:ves-website/bench/angle_of/measure
  (:use #:common-lisp)
  (:import-from #:ves-website/bench/build/projects
                #:*arm-emulator* #:build-target-project #:count-instructions #:fill-program)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/json #:make-object #:write-json)
  (:import-from #:ves-website/builder/common/texts #:split-words)
  (:import-from #:ves-website/tools/running/commands #:run-or-stop)
  (:export #:main))

(in-package #:ves-website/bench/angle_of/measure)

(defparameter *few* 20)
(defparameter *many* 1020)
(defparameter *all* 1000000)

(defparameter *float-unit* '("-mfloat-abi=hard" "-mfpu=fpv4-sp-d16"))
(defparameter *c-compiler* '("arm-none-eabi-gcc" "-O2" "-mcpu=cortex-m4" "-mthumb"))
(defparameter *link-flags* '("--specs=rdimon.specs" "-Wl,-Ttext-segment=0x100000" "-lm"))

(defun name-program (language is-called count is-shown)
  (format nil "~a-~:[empty~;full~]-~d-~:[quiet~;shown~]" language is-called count is-shown))

(defun build-ves (work-folder target is-called count is-shown)
  (let ((source (fill-program (locate "bench/angle_of/six.ves")
                              (list "COUNT" (format nil "~d" count)
                                    "CALL" (if is-called
                                               "angle_bits(up, across)"
                                               "bits(up, u32) ^ bits(across, u32)")
                                    "SHOWN" (if is-shown "true" "false"))))
        (folder (uiop:strcat (name-program target is-called count is-shown) "/")))
    (build-target-project (merge-pathnames folder work-folder)
                          target
                          (list (cons "main.ves" source)))))

(defun build-c (work-folder flags is-called count is-shown)
  (let* ((language (if flags "c-hard" "c-soft"))
         (name (name-program language is-called count is-shown))
         (program (merge-pathnames name work-folder)))
    (run-or-stop (append *c-compiler*
                         flags
                         (list (format nil "-DCOUNT=~d" count)
                               (format nil "-DCALLS=~d" (if is-called 1 0)))
                         (and is-shown '("-DSHOW"))
                         (list (locate "bench/angle_of/main.c"))
                         *link-flags*
                         (list "-o" program)))

    program))

(defun count-loop (work-folder build target is-called)
  "The instructions that a program takes for its last 1,000 rounds."
  (flet ((count-program (count)
           (count-instructions (funcall build work-folder target is-called count nil)
                               (merge-pathnames "trace" work-folder))))
    (- (count-program *many*) (count-program *few*))))

(defun count-call (work-folder build target)
  "The mean instructions of one call, without those of the loop."
  (let ((work (- (count-loop work-folder build target t)
                 (count-loop work-folder build target nil))))
    (nth-value 0 (round work (- *many* *few*)))))

(defun build-judge (work-folder)
  "A program that works out the nearest f32 with MPFR."
  (let ((judge (merge-pathnames "judge" work-folder)))
    (run-or-stop (list "gcc" "-O2" (locate "bench/angle_of/judge.c") "-lmpfr" "-lm" "-o" judge))

    judge))

(defun judge-answers (judge name answers)
  "How many answers differ from the nearest f32, and how many of glibc do."
  (destructuring-bind (line-count wrong-count glibc-wrong-count)
      (mapcar #'parse-integer (split-words (run-or-stop (list judge) :input answers)))
    (unless (= line-count *all*)
      (error "~a gave ~d answers" name line-count))

    (values wrong-count glibc-wrong-count)))

(defun count-missed (work-folder)
  "What each program answers for all pairs of numbers, beside the nearest f32."
  (let ((judge (build-judge work-folder))
        (missed (make-object)))
    (flet ((judge-program (name words)
             (multiple-value-bind (wrong-count glibc-wrong-count)
                 (judge-answers judge name (run-or-stop words))
               (setf (gethash name missed) wrong-count
                     (gethash "C, glibc" missed) glibc-wrong-count))))
      (judge-program "Ves, x86-64" (list (build-ves work-folder "LinuxX86_64" t *all* t)))
      (judge-program "Ves, Cortex-M4"
                     (append *arm-emulator* (list (build-ves work-folder "LinuxThumb" t *all* t))))
      (judge-program "C, newlib"
                     (append *arm-emulator* (list (build-c work-folder *float-unit* t *all* t)))))

    missed))

(defun count-all-calls (work-folder)
  (make-object "Ves" (count-call work-folder #'build-ves "LinuxThumb")
               "C, float unit" (count-call work-folder #'build-c *float-unit*)
               "C, no float unit" (count-call work-folder #'build-c '())))

(defun main (words)
  (let ((work-folder (uiop:ensure-directory-pathname (first words))))
    (ensure-directories-exist work-folder)

    (write-json (locate "bench/numbers/angle_of.json")
                (make-object "pairs" *all*
                             "missed" (count-missed work-folder)
                             "instructions" (count-all-calls work-folder)))

    t))
