;;;; The work and the size of the benchmark programs on each instruction set.

(defpackage #:ves-website/builder/work-tables
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/benchmark-jobs #:*jobs* #:job-name)
  (:import-from #:ves-website/builder/figures
                #:format-bytes #:format-times #:make-figure-cell #:make-figure-row
                #:make-figure-table)
  (:import-from #:ves-website/builder/numbers #:divide #:find-geometric-mean #:format-fixed)
  (:import-from #:ves-website/builder/platforms #:*instruction-sets*)
  (:import-from #:ves-website/builder/results #:count-bytes #:count-work #:pick-rows)
  (:export #:describe-work-without #:make-since-table #:make-size-table #:make-speed-table))

(in-package #:ves-website/builder/work-tables)

;; The heading of a column, the language and the mode of its build.
(defstruct (build (:constructor make-build (heading language mode)))
  heading language mode)

(defparameter *version-6* (make-build "Ves" "Ves" "version 6"))
(defparameter *measure* (make-build "GCC -O2" "C" "GCC -O2"))

(defparameter *fast-builds*
  (list *version-6*
        *measure*
        (make-build "GCC -O3" "C" "GCC -O3")
        (make-build "Clang -O3" "C" "Clang -O3")
        (make-build "C++ -O2" "C++" "GCC -O2")
        (make-build "Rust" "Rust" "opt-level=3")
        (make-build "Ada" "Ada" "GNAT -O2")))

(defparameter *small-builds*
  (list *version-6*
        (make-build "GCC -Os" "C" "GCC -Os")
        *measure*
        (make-build "Clang -Oz" "C" "Clang -Oz")
        (make-build "C++ -Os" "C++" "GCC -Os")
        (make-build "Rust" "Rust" "opt-level=z")
        (make-build "Ada" "Ada" "GNAT -Os")))

(defparameter *ves-builds*
  (list (make-build "First compiler" "Ves" "release")
        (make-build "Version 6" "Ves" "version 6")))

(defparameter *job-names* (mapcar #'job-name *jobs*))

(defun find-row (job platform build)
  (first (pick-rows :job job
                    :platform platform
                    :language (build-language build)
                    :mode (build-mode build))))

(defun compare-work (platform build &optional (jobs *job-names*))
  "The mean over the programs of the work against the C that GCC builds at -O2."
  (find-geometric-mean (loop for job in jobs
                             collect (divide (count-work (find-row job platform build))
                                             (count-work (find-row job platform *measure*))))))

(defun describe-work-without (left-out-job)
  "The least and the most work of Ves over the instruction sets, without one program."
  (let* ((jobs (remove left-out-job *job-names* :test #'string=))
         (factors (loop for (platform) in *instruction-sets*
                        collect (compare-work platform *version-6* jobs))))
    (format nil "~a to ~a"
            (format-fixed (reduce #'min factors) 1)
            (format-fixed (reduce #'max factors) 1))))

(defun make-work-cells (platform builds is-best-marked)
  "Factors that read the same are both the best, whatever digits lie behind them."
  (let* ((factors (mapcar (lambda (build) (compare-work platform build)) builds))
         (least (format-times (reduce #'min factors))))
    (loop for text in (mapcar #'format-times factors)
          collect (make-figure-cell text (and is-best-marked (string= text least))))))

(defun make-table (builds make-cells)
  (make-figure-table '("Instruction set")
                     (mapcar #'build-heading builds)
                     (loop for (platform . name) in *instruction-sets*
                           collect (make-figure-row name (funcall make-cells platform)))))

(defun make-speed-table ()
  (make-table *fast-builds*
              (lambda (platform) (make-work-cells platform *fast-builds* t))))

(defun make-since-table ()
  (make-table *ves-builds*
              (lambda (platform) (make-work-cells platform *ves-builds* nil))))

(defun add-sizes (platform build)
  "The bytes of all the programs together."
  (loop for job in *job-names*
        sum (count-bytes (find-row job platform build))))

(defun make-size-cells (platform)
  (let* ((totals (mapcar (lambda (build) (add-sizes platform build)) *small-builds*))
         (least (reduce #'min totals)))
    (loop for total in totals
          collect (make-figure-cell (format-bytes total) (= total least)))))

(defun make-size-table ()
  (make-table *small-builds* #'make-size-cells))
