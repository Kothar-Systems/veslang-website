;;;; Counts the instructions that one round of each job takes in Ves, and writes them to
;;;; bench/numbers/instructions.json. The first word is the folder for the projects. The others
;;;; name jobs, and without them it counts all. STEP of the shell names the program of
;;;; bench/tools/step.c.

(defpackage #:ves-website/bench/instructions
  (:use #:common-lisp)
  (:import-from #:ves-website/bench/build/image-size #:read-loaded-size)
  (:import-from #:ves-website/bench/build/machines #:run-by-steps)
  (:import-from #:ves-website/bench/build/projects
                #:build-program #:count-traced-run #:write-job-project)
  (:import-from #:ves-website/bench/expected/answers #:*job-names* #:format-answer)
  (:import-from #:ves-website/builder/benchmarks/results #:count-work #:pick-rows)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/json #:field #:make-object #:read-json #:write-json)
  (:import-from #:ves-website/builder/common/numbers #:find-geometric-mean)
  (:export #:*platforms* #:main))

(in-package #:ves-website/bench/instructions)

;; The name of a platform, its target in Ves and its emulator.
(defparameter *platforms*
  '(("x86-64" "LinuxX86_64" nil) ("rv64" "LinuxRISCV64" "qemu-riscv64")
    ("sifive" "LinuxRISCV32" "qemu-riscv32") ("stm32f405" "LinuxThumb" "qemu-arm")
    ("aarch64" "LinuxArm64" "qemu-aarch64")))

(defun count-run (program emulator rounds)
  "Gives the answer and the instructions of a run.
A program does one round, and one more for each argument."
  (let ((words (cons program (loop for i from 2 to rounds collect i))))
    (if emulator
        (count-traced-run (list emulator) (merge-pathnames "trace" program) words)
        (run-by-steps words))))

(defun count-right-run (program emulator job rounds)
  (multiple-value-bind (output count) (count-run program emulator rounds)
    (let ((answer (string-trim '(#\Newline) output))
          (wanted-answer (format-answer job rounds)))
      (unless (string= answer wanted-answer)
        (error "~d rounds gave ~s, wanted ~a" rounds answer wanted-answer)))

    count))

(defun measure-job (work-folder platform target emulator job)
  "The size of a job and its instructions in one round, without the start of the program."
  (let ((folder (merge-pathnames (format nil "~a-~a/" platform job) work-folder)))
    (write-job-project folder target job)

    (let* ((program (build-program folder))
           (first-count (count-right-run program emulator job 1))
           (last-count (count-right-run program emulator job 3)))
      (make-object "job" job
                   "platform" platform
                   "language" "Ves"
                   "mode" "current"
                   "bytes" (read-loaded-size program)
                   "instructions" (round (- last-count first-count) 2)))))

(defun compare-with-gcc (row)
  (let ((gcc-row (first (pick-rows :job (field row "job")
                                   :platform (field row "platform")
                                   :language "C"
                                   :mode "GCC -O2"))))
    (/ (count-work row) (float (count-work gcc-row) 1d0))))

(defun measure-or-complain (work-folder platform target emulator job)
  (handler-case
      (let ((row (measure-job work-folder platform target emulator job)))
        (format t "~a ~a ~d ~,2f ~d~%"
                platform job (count-work row) (compare-with-gcc row) (field row "bytes"))
        (finish-output)

        row)
    (error (fault)
      (format t "~a ~a ~a~%" platform job fault)

      nil)))

(defun measure-platform (work-folder platform target emulator jobs)
  (let ((rows (loop for job in jobs
                    for row = (measure-or-complain work-folder platform target emulator job)
                    when row
                      collect row)))
    (when rows
      (format t "~a: ~d right, ~,2f times GCC -O2~%"
              platform
              (length rows)
              (find-geometric-mean (mapcar #'compare-with-gcc rows))))

    rows))

(defun name-row (row)
  (format nil "~a|~a" (field row "job") (field row "platform")))

(defun store-rows (rows)
  "Writes the rows, and keeps the old ones of jobs that were not measured."
  (let* ((path (locate "bench/numbers/instructions.json"))
         (kept-rows (set-difference (read-json path) rows :key #'name-row :test #'string=)))
    (write-json path (sort (append rows kept-rows) #'string< :key #'name-row) :indent 0)))

(defun main (words)
  (let* ((work-folder (uiop:ensure-directory-pathname (first words)))
         (jobs (or (rest words) *job-names*))
         (rows (loop for (platform target emulator) in *platforms*
                     append (measure-platform work-folder platform target emulator jobs))))
    (store-rows rows)

    (= (length rows) (* (length *platforms*) (length jobs)))))
