;;;; Times one round of each job on this computer, in nanoseconds. The first word is the folder for
;;;; the programs. The others name jobs. Without them it times all and writes
;;;; bench/numbers/time.json.

(defpackage #:ves-website/bench/time
  (:use #:common-lisp)
  (:import-from #:ves-website/bench/build/builds #:name-kind)
  (:import-from #:ves-website/bench/build/compilers
                #:build-for-this-machine #:build-ves-job #:pick-kinds)
  (:import-from #:ves-website/bench/build/runtimes #:write-ada-runtimes)
  (:import-from #:ves-website/bench/expected/answers #:*job-names*)
  (:import-from #:ves-website/builder/benchmarks/results #:count-work #:pick-rows)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/json #:make-object #:write-json)
  (:import-from #:ves-website/tools/running/commands #:run-or-stop #:write-word)
  (:export #:main))

(in-package #:ves-website/bench/time)

(defparameter *turns* 5)

;; The number of CLOCK_MONOTONIC on Linux.
(defparameter *steady-clock* 1)

;; A run lasts 15 ms or more, so that the time to start a program hardly counts.
(defparameter *instructions* 800000000)
(defparameter *modes* '("GCC -O2" "GCC -O3" "Clang -O3" "opt-level=3" "GNAT -O2"))

;; A build with the words that run all rounds, those that run a single one, and the shortest time
;; of both so far in nanoseconds.
(defstruct build
  name all-words single-words (all-time nil) (single-time nil))

(defun keep-to-one-core ()
  "Takes the first core of TURN_CPUS, if the queue of the machine gives some.
The programs that this one starts stay on the same core."
  (let ((cores (uiop:getenv "TURN_CPUS")))
    (when cores
      (run-or-stop (list "taskset" "-cp"
                         (first (uiop:split-string cores :separator ","))
                         (sb-unix:unix-getpid))))))

(defun choose-rounds (job)
  (let ((row (first (pick-rows :job job :platform "x86-64" :language "C" :mode "GCC -O2"))))
    (floor *instructions* (count-work row))))

(defun make-builds (work-folder job rounds)
  (let ((program (write-word (build-ves-job work-folder job "timed.ves"))))
    (cons (make-build :name "Ves"
                      :all-words (list program (write-word rounds))
                      :single-words (list program "1"))
          (loop for kind in (pick-kinds *modes*)
                for all-image = (build-for-this-machine work-folder kind job rounds)
                for single-image = (build-for-this-machine work-folder kind job 1)
                collect (make-build :name (name-kind kind)
                                    :all-words (list (write-word all-image))
                                    :single-words (list (write-word single-image)))))))

(defun read-clock ()
  "Nanoseconds since some moment in the past."
  (multiple-value-bind (seconds nanoseconds) (sb-unix:clock-gettime *steady-clock*)
    (+ (* seconds 1000000000) nanoseconds)))

(defun time-words (words)
  "Gives the time until the program has closed its output, and what it wrote."
  (let* ((start-time (read-clock))
         (process (sb-ext:run-program (first words) (rest words) :wait nil :output :stream))
         (answer (uiop:slurp-stream-string (sb-ext:process-output process)))
         (passed-time (- (read-clock) start-time)))
    (sb-ext:process-wait process)
    (sb-ext:process-close process)

    (values passed-time answer)))

(defun time-build (build)
  "Keeps the shortest times, and gives the answer of all rounds."
  (multiple-value-bind (all-time answer) (time-words (build-all-words build))
    (let ((single-time (time-words (build-single-words build))))
      (setf (build-all-time build) (min all-time (or (build-all-time build) all-time))
            (build-single-time build)
            (min single-time (or (build-single-time build) single-time))))

    answer))

(defun find-round-time (build rounds)
  "The time of one round with one digit behind the point, without the start of the program."
  (let ((round-time (/ (- (build-all-time build) (build-single-time build)) (1- rounds))))
    (/ (round (* round-time 10)) 10d0)))

(defun time-job (work-folder job)
  "The time of one round by build, from the shortest runs of all turns."
  (let* ((rounds (choose-rounds job))
         (builds (make-builds work-folder job rounds))
         (answers (loop repeat *turns*
                        append (mapcar #'time-build builds))))
    (when (rest (remove-duplicates answers :test #'string=))
      (error "the programs of ~a do not agree" job))

    (apply #'make-object
           (loop for build in builds
                 collect (build-name build)
                 collect (find-round-time build rounds)))))

(defun print-times (job times)
  (format t "~a~%" job)

  (maphash (lambda (name time) (format t "    ~20a ~10,1f~%" name time)) times)
  (finish-output))

(defun main (words)
  (let ((work-folder (uiop:ensure-directory-pathname (first words)))
        (results (make-object)))
    (ensure-directories-exist work-folder)
    (keep-to-one-core)
    (write-ada-runtimes work-folder)

    (dolist (job (or (rest words) *job-names*))
      (let ((times (time-job work-folder job)))
        (print-times job times)
        (setf (gethash job results) times)))

    (unless (rest words)
      (write-json (locate "bench/numbers/time.json") results))

    t))
