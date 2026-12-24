;;;; Times how long six compilers take to build all jobs, in seconds of the processor, and writes
;;;; them to bench/numbers/buildtime.json. The word is an empty folder for the builds.

(defpackage #:ves-website/bench/buildtime
  (:use #:common-lisp)
  (:import-from #:ves-website/bench/build/builds #:build-start #:name-kind)
  (:import-from #:ves-website/bench/build/compilers
                #:build-for-this-machine #:pick-kinds #:write-ves-job)
  (:import-from #:ves-website/bench/build/platforms #:find-platform)
  (:import-from #:ves-website/bench/build/projects #:build-program)
  (:import-from #:ves-website/bench/build/runtimes #:write-ada-runtimes)
  (:import-from #:ves-website/bench/expected/answers #:*job-names*)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/json #:make-object #:write-json)
  (:export #:main))

(in-package #:ves-website/bench/buildtime)

(defparameter *turns* 3)
(defparameter *modes* '("GCC -O2" "Clang -O2" "opt-level=3" "GNAT -O2"))

(defun read-processor-time ()
  "The microseconds that all tools started by this script took up to this point."
  (multiple-value-bind (is-known user-time system-time)
      (sb-unix:unix-getrusage sb-unix:rusage_children)
    (declare (ignore is-known))
    (+ user-time system-time)))

(defun time-builds (build)
  "The seconds that the function takes for all jobs."
  (let ((start-time (read-processor-time)))
    (mapc build *job-names*)

    (/ (- (read-processor-time) start-time) 1d6)))

(defun time-ves (work-folder)
  (let ((folders (loop for job in *job-names*
                       collect (cons job (write-ves-job work-folder job "six.ves")))))
    (time-builds (lambda (job)
                   (build-program (cdr (assoc job folders :test #'string=)))))))

(defun time-kind (work-folder kind)
  (time-builds (lambda (job) (build-for-this-machine work-folder kind job))))

(defun time-turn (work-folder)
  "Pairs of a build and its seconds, with the parts that all builds share made before."
  (ensure-directories-exist work-folder)
  (write-ada-runtimes work-folder)
  (build-start work-folder (find-platform "x86-64") 1)

  (cons (cons "Ves" (time-ves work-folder))
        (loop for kind in (pick-kinds *modes*)
              collect (cons (name-kind kind) (time-kind work-folder kind)))))

(defun find-best-time (name turns)
  "The shortest time of a build, with three digits behind the point."
  (let ((times (loop for turn in turns
                     collect (cdr (assoc name turn :test #'string=)))))
    (/ (round (* (reduce #'min times) 1000)) 1000d0)))

(defun main (words)
  (let* ((folder (uiop:ensure-directory-pathname (first words)))
         (turns (loop for i below *turns*
                      collect (time-turn (merge-pathnames (format nil "turn-~d/" i) folder))))
         (best-times (loop for (name) in (first turns)
                           collect name
                           collect (find-best-time name turns))))
    (format t "~{~20a ~5,3f s~%~}" best-times)
    (write-json (locate "bench/numbers/buildtime.json") (apply #'make-object best-times))

    t))
