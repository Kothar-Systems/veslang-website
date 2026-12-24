;;;; The work and the size of one benchmark program on every platform.

(defpackage #:ves-website/builder/benchmarks/job-tables
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/benchmarks/figures
                #:format-bytes #:format-steps #:make-figure-cell #:make-figure-row
                #:make-figure-table)
  (:import-from #:ves-website/builder/benchmarks/platforms #:*platforms*)
  (:import-from #:ves-website/builder/benchmarks/results
                #:count-bytes #:count-work #:has-value #:pick-rows)
  (:export #:make-job-sizes #:make-job-work))

(in-package #:ves-website/builder/benchmarks/job-tables)

(defstruct column
  heading language is-current)

(defparameter *columns*
  (list (make-column :heading "Ves" :language "Ves" :is-current t)
        (make-column :heading "Ves, old" :language "Ves")
        (make-column :heading "C" :language "C")
        (make-column :heading "C++" :language "C++")
        (make-column :heading "Rust" :language "Rust")
        (make-column :heading "Ada" :language "Ada")))

(defun is-in-column (build column)
  (and (has-value build "language" (column-language column))
       (eq (has-value build "mode" "current") (column-is-current column))))

(defun find-least-figure (builds column measure-build)
  "Gives NIL where no build of the column has a figure."
  (let ((figures (loop for build in builds
                       for figure = (funcall measure-build build)
                       when (and figure (is-in-column build column))
                         collect figure)))
    (and figures (reduce #'min figures))))

(defun make-cells (figures platform format-figure)
  (let ((best (reduce #'min (remove nil figures))))
    (loop for figure in figures
          collect (make-figure-cell (if figure (funcall format-figure figure platform) "")
                                    (eql figure best)))))

(defun make-platform-row (job platform name measure-build format-figure)
  "A platform with no figures at all has no row."
  (let* ((builds (pick-rows :job job :platform platform))
         (figures (loop for column in *columns*
                        collect (find-least-figure builds column measure-build))))
    (when (some #'identity figures)
      (make-figure-row name (make-cells figures platform format-figure)))))

(defun make-job-table (job measure-build format-figure)
  (make-figure-table '("Platform")
                     (mapcar #'column-heading *columns*)
                     (loop for (platform . name) in *platforms*
                           collect (make-platform-row job platform name measure-build
                                                      format-figure))))

(defun make-job-work (job)
  (make-job-table job #'count-work #'format-steps))

(defun make-job-sizes (job)
  (make-job-table job
                  #'count-bytes
                  (lambda (size platform)
                    (declare (ignore platform))
                    (format-bytes size))))
