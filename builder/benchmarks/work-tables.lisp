;;;; The work and the size of the benchmark programs on each instruction set.

(defpackage #:ves-website/builder/benchmarks/work-tables
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/benchmarks/figures
                #:format-bytes #:format-times #:make-figure-cell #:make-figure-row
                #:make-figure-table)
  (:import-from #:ves-website/builder/benchmarks/jobs #:*jobs* #:job-name)
  (:import-from #:ves-website/builder/benchmarks/platforms #:*instruction-sets*)
  (:import-from #:ves-website/builder/benchmarks/results
                #:count-bytes #:count-work #:pick-rows #:read-rows)
  (:import-from #:ves-website/builder/common/json #:field)
  (:import-from #:ves-website/builder/common/numbers
                #:divide #:find-geometric-mean #:format-count #:format-fixed)
  (:import-from #:ves-website/builder/version #:name-version)
  (:export #:describe-fixed-part #:describe-job-code #:describe-work-without #:make-since-table
           #:make-size-table #:make-speed-table))

(in-package #:ves-website/builder/benchmarks/work-tables)

;; The heading of a column, the language and the mode of its build.
(defstruct (build (:constructor make-build (heading language mode)))
  heading language mode)

(defparameter *current-ves* (make-build "Ves" "Ves" "current"))
(defparameter *measure* (make-build "GCC -O2" "C" "GCC -O2"))
(defparameter *small-c* (make-build "GCC -Os" "C" "GCC -Os"))

(defparameter *fast-builds*
  (list *current-ves*
        *measure*
        (make-build "GCC -O3" "C" "GCC -O3")
        (make-build "Clang -O3" "C" "Clang -O3")
        (make-build "C++ -O2" "C++" "GCC -O2")
        (make-build "Rust" "Rust" "opt-level=3")
        (make-build "Ada" "Ada" "GNAT -O2")))

(defparameter *small-builds*
  (list *current-ves*
        *small-c*
        *measure*
        (make-build "Clang -Oz" "C" "Clang -Oz")
        (make-build "C++ -Os" "C++" "GCC -Os")
        (make-build "Rust" "Rust" "opt-level=z")
        (make-build "Ada" "Ada" "GNAT -Os")))

(defparameter *ves-builds*
  (list (make-build "First compiler" "Ves" "release")
        (make-build (name-version) "Ves" "current")))

(defparameter *job-names* (mapcar #'job-name *jobs*))

;; The bytes of a program whose job does nothing, by platform and language.
(defparameter *fixed-parts* (read-rows "fixed_part.json"))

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

(defun describe-range (format-number measure-platform)
  "The least and the most of a number over the instruction sets."
  (let ((numbers (loop for (platform) in *instruction-sets*
                       collect (funcall measure-platform platform))))
    (format nil "~a to ~a"
            (funcall format-number (reduce #'min numbers))
            (funcall format-number (reduce #'max numbers)))))

(defun format-factor (factor)
  (format-fixed factor 1))

(defun describe-work-without (left-out-job)
  "The work of Ves beside GCC, without one program."
  (let ((jobs (remove left-out-job *job-names* :test #'string=)))
    (describe-range #'format-factor
                    (lambda (platform) (compare-work platform *current-ves* jobs)))))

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

(defun find-fixed-part (platform language)
  (field (field *fixed-parts* platform) language))

(defun describe-fixed-part (language)
  (describe-range #'format-count
                  (lambda (platform) (find-fixed-part platform language))))

(defun add-job-code (platform build)
  "The bytes of all the programs without the part that each of them carries."
  (- (add-sizes platform build)
     (* (length *job-names*) (find-fixed-part platform (build-language build)))))

(defun describe-job-code ()
  "The size of the jobs alone in Ves beside GCC at -Os."
  (describe-range #'format-factor
                  (lambda (platform)
                    (divide (add-job-code platform *current-ves*)
                            (add-job-code platform *small-c*)))))

(defun make-size-cells (platform)
  (let* ((totals (mapcar (lambda (build) (add-sizes platform build)) *small-builds*))
         (least (reduce #'min totals)))
    (loop for total in totals
          collect (make-figure-cell (format-bytes total) (= total least)))))

(defun make-size-table ()
  (make-table *small-builds* #'make-size-cells))
