;;;; The work and the size of the benchmark programs on each instruction set.

(defpackage #:ves-website/builder/benchmarks/work-tables
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/benchmarks/figures
                #:format-bytes #:make-figure-cell #:make-figure-row
                #:make-figure-table)
  (:import-from #:ves-website/builder/benchmarks/jobs #:*jobs* #:job-name #:link-job)
  (:import-from #:ves-website/builder/benchmarks/platforms #:*instruction-sets*)
  (:import-from #:ves-website/builder/benchmarks/results
                #:count-bytes #:count-work #:pick-rows #:read-rows)
  (:import-from #:ves-website/builder/common/json #:field)
  (:import-from #:ves-website/builder/common/numbers
                #:describe-difference #:divide #:find-geometric-mean #:format-count)
  (:import-from #:ves-website/builder/common/texts #:join-texts)
  (:import-from #:ves-website/builder/html/html #:element)
  (:export #:describe-fixed-part #:describe-job-code #:describe-work #:make-other-work-tables
           #:make-size-table #:make-work-table))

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

;; The instruction set that the page opens with, a Cortex-M4.
(defparameter *main-platform* "stm32f405")

(defparameter *job-names* (mapcar #'job-name *jobs*))

;; The bytes of a program whose job does nothing, by platform and language.
(defparameter *fixed-parts* (read-rows "fixed_part.json"))

(defun find-row (job platform build)
  (first (pick-rows :job job
                    :platform platform
                    :language (build-language build)
                    :mode (build-mode build))))

(defun compare-work (job platform build)
  (divide (count-work (find-row job platform *current-ves*))
          (count-work (find-row job platform build))))

(defun find-build (heading)
  (find heading *fast-builds* :key #'build-heading :test #'string=))

(defun describe-work (heading &optional left-out-job)
  "How many more or fewer instructions Ves takes than another build, as the mean over the jobs."
  (let ((build (find-build heading)))
    (describe-difference (find-geometric-mean
                          (loop for job in (remove left-out-job *job-names* :test #'equal)
                                collect (compare-work job *main-platform* build)))
                         "fewer")))

(defun describe-range (format-number measure-platform)
  "The least and the most of a number over the instruction sets."
  (let ((numbers (loop for (platform) in *instruction-sets*
                       collect (funcall measure-platform platform))))
    (format nil "~a to ~a"
            (funcall format-number (reduce #'min numbers))
            (funcall format-number (reduce #'max numbers)))))

(defun make-work-cells (job platform)
  (let* ((counts (loop for build in *fast-builds*
                       collect (round (count-work (find-row job platform build)))))
         (least (reduce #'min counts)))
    (loop for count in counts
          collect (make-figure-cell (format-count count) (= count least)))))

(defun make-platform-table (platform)
  (make-figure-table '("One round of")
                     (mapcar #'build-heading *fast-builds*)
                     (loop for job in *jobs*
                           collect (make-figure-row (link-job job)
                                                    (make-work-cells (job-name job) platform)))))

(defun make-work-table ()
  (make-platform-table *main-platform*))

(defun make-other-work-tables ()
  (join-texts "" (loop for (platform . name) in *instruction-sets*
                       unless (string= platform *main-platform*)
                         collect (element "h3" nil name)
                         and collect (make-platform-table platform))))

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

(defun describe-job-code (language)
  "The size of the jobs alone, in Ves or in C from GCC at -Os."
  (let ((build (if (string= language "Ves") *current-ves* *small-c*)))
    (format-bytes (add-job-code *main-platform* build))))

(defun make-size-cells (platform)
  (let* ((totals (mapcar (lambda (build) (add-sizes platform build)) *small-builds*))
         (least (reduce #'min totals)))
    (loop for total in totals
          collect (make-figure-cell (format-bytes total) (= total least)))))

(defun make-size-table ()
  (make-figure-table '("Instruction set")
                     (mapcar #'build-heading *small-builds*)
                     (loop for (platform . name) in *instruction-sets*
                           collect (make-figure-row name (make-size-cells platform)))))
