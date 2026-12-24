;;;; Counts the instructions of the f32 functions in Ves and in newlib, and writes them into
;;;; bench/numbers/math.json. The word is a folder for the programs.

(defpackage #:ves-website/bench/math_work/measure
  (:use #:common-lisp)
  (:import-from #:ves-website/bench/build/projects
                #:build-target-project #:count-instructions #:fill-program)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/json #:field #:read-json #:write-json)
  (:import-from #:ves-website/builder/common/texts #:cut-end #:cut-start #:holds #:starts-with)
  (:import-from #:ves-website/tools/running/commands #:run-or-stop)
  (:import-from #:ves-website/tools/running/threads #:map-in-parallel)
  (:export #:main))

(in-package #:ves-website/bench/math_work/measure)

(defparameter *threads* 2)
(defparameter *few* 100)
(defparameter *many* 1100)

(defparameter *c-compiler* '("arm-none-eabi-gcc" "-O2" "-mcpu=cortex-m4" "-mthumb"))
(defparameter *link-flags* '("--specs=rdimon.specs" "-Wl,-Ttext-segment=0x100000" "-lm"))

;; The inputs as the bits of an f32.
(defparameter *smallest* "0x3A800000")
(defparameter *one* "0x3F800000")
(defparameter *ten* "0x41200000")
(defparameter *kilo* "0x44800000")
(defparameter *top-of-e* "0x42B00000")
(defparameter *top-of-two* "0x42F00000")
(defparameter *top-of-ten* "0x42180000")

(defparameter *e-rule* "x <= 88.72283")
(defparameter *arc-rule* "x >= -1.0 and x <= 1.0")
(defparameter *positive* "x > 0.0")
(defparameter *hyperbolic-rule* "x >= -89.415985 and x <= 89.415985")
(defparameter *any* "x <= 1.0 or x > 1.0")

;; The name in Ves, the largest input, whether it takes both signs, and its rule.
(defstruct (math-function (:constructor make-math-function (name largest has-both-signs rule)))
  name largest has-both-signs rule)

(defparameter *functions*
  (list (make-math-function "exponential" *top-of-e* t *e-rule*)
        (make-math-function "exponential_two" *top-of-two* t "x < 128.0")
        (make-math-function "exponential_ten" *top-of-ten* t "x <= 38.531837")
        (make-math-function "exponential_less_one" *top-of-e* t *e-rule*)
        (make-math-function "logarithm" *kilo* nil *positive*)
        (make-math-function "logarithm_two" *kilo* nil *positive*)
        (make-math-function "logarithm_ten" *kilo* nil *positive*)
        (make-math-function "logarithm_plus_one" *kilo* nil "x > -1.0")
        (make-math-function "sine" *ten* t *any*)
        (make-math-function "cosine" *ten* t *any*)
        (make-math-function "tangent" *ten* t *any*)
        (make-math-function "arc_sine" *one* t *arc-rule*)
        (make-math-function "arc_cosine" *one* t *arc-rule*)
        (make-math-function "arc_tangent" *kilo* t *any*)
        (make-math-function "square_root" *kilo* nil "x >= 0.0")
        (make-math-function "inverse_square_root" *kilo* nil *positive*)
        (make-math-function "sine_of_half_turns" *ten* t *any*)
        (make-math-function "cosine_of_half_turns" *ten* t *any*)
        (make-math-function "cube_root" *kilo* t *any*)
        (make-math-function "hyperbolic_sine" *top-of-e* t *hyperbolic-rule*)
        (make-math-function "hyperbolic_cosine" *top-of-e* t *hyperbolic-rule*)
        (make-math-function "hyperbolic_tangent" *ten* t *any*)))

(defun find-function (row)
  "The job of a row is called sine-f32 where the function is called sine."
  (let ((name (substitute #\_ #\- (cut-end "-f32" (field row "job")))))
    (or (find name *functions* :key #'math-function-name :test #'string=)
        (error "no function has the name ~a" name))))

(defun name-program (language math-function count is-called)
  (format nil "~a-~a-~d-~:[empty~;full~]"
          language
          (math-function-name math-function)
          count
          is-called))

(defun build-ves (work-folder math-function count is-called)
  (let* ((name (math-function-name math-function))
         (call (if is-called (format nil "Float32::~a(x)" name) "x"))
         (signs (if (math-function-has-both-signs math-function) "0x80000000" "0"))
         (source (fill-program (locate "bench/math_work/main.ves")
                               (list "LOW" *smallest*
                                     "HIGH" (math-function-largest math-function)
                                     "SIGNS" signs
                                     "COUNT" (format nil "~d" count)
                                     "RULE" (math-function-rule math-function)
                                     "CALL" call)))
         (folder (uiop:strcat (name-program "ves" math-function count is-called) "/")))
    (build-target-project (merge-pathnames folder work-folder)
                          "LinuxThumb"
                          (list (cons "main.ves" source)))))

(defun make-c-call (call)
  "The code of a call in C. A call such as 1/sqrtf stands for one divided by it."
  (if (starts-with "1/" call)
      (format nil "1.0f / ~a(x)" (cut-start "1/" call))
      (format nil "~a(x)" call)))

(defun build-newlib (work-folder math-function row count is-called)
  (let* ((has-float-unit (holds "hardware" (field row "mode")))
         (language (if has-float-unit "c-hard" "c-soft"))
         (name (name-program language math-function count is-called))
         (program (merge-pathnames name work-folder))
         (signs (if (math-function-has-both-signs math-function) 1 0)))
    (run-or-stop (append *c-compiler*
                         (if has-float-unit
                             '("-mfloat-abi=hard" "-mfpu=fpv4-sp-d16")
                             '("-mfloat-abi=soft"))
                         (list (format nil "-DLOW=~au" *smallest*)
                               (format nil "-DHIGH=~au" (math-function-largest math-function))
                               (format nil "-DSIGNS=~d" signs)
                               (format nil "-DCOUNT=~d" count)
                               (format nil "-DCALL=~a"
                                       (if is-called (make-c-call (field row "call")) "x"))
                               (locate "bench/math_work/main.c"))
                         *link-flags*
                         (list "-o" program)))

    program))

(defun build-row-program (work-folder row count is-called)
  (let ((math-function (find-function row)))
    (if (string= (field row "language") "Ves")
        (build-ves work-folder math-function count is-called)
        (build-newlib work-folder math-function row count is-called))))

(defun count-loop (work-folder row is-called)
  "The instructions that a program takes for its last 1,000 rounds."
  (flet ((count-program (count)
           (let ((program (build-row-program work-folder row count is-called)))
             (count-instructions program (make-pathname :type "trace" :defaults program)))))
    (- (count-program *many*) (count-program *few*))))

(defun count-row (work-folder row)
  "The mean instructions of a call, with two digits behind the point and without the loop."
  (let ((work (- (count-loop work-folder row t) (count-loop work-folder row nil))))
    (/ (round (* 100 work) (- *many* *few*)) 100d0)))

(defun main (words)
  (let* ((work-folder (uiop:ensure-directory-pathname (first words)))
         (path (locate "bench/numbers/math.json"))
         (rows (read-json path))
         (counted-rows (remove-if-not (lambda (row) (field row "instructions")) rows)))
    (ensure-directories-exist work-folder)

    (loop for row in counted-rows
          for count in (map-in-parallel *threads*
                                        (lambda (row) (count-row work-folder row))
                                        counted-rows)
          do (format t "~28a ~8a ~10,2f ~10,2f~%"
                     (field row "job") (field row "language") (field row "instructions") count)
             (setf (gethash "instructions" row) count))

    (write-json path rows)

    t))
