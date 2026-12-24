;;;; Builds the jobs for this computer as each language does it, for the scripts that time them.

(defpackage #:ves-website/bench/build/compilers
  (:use #:common-lisp)
  (:import-from #:ves-website/bench/build/builds #:*kinds* #:build-image #:kind-mode)
  (:import-from #:ves-website/bench/build/platforms #:find-platform)
  (:import-from #:ves-website/bench/build/projects #:build-program #:write-job-project)
  (:export #:build-for-this-machine #:build-ves-job #:pick-kinds #:write-ves-job))

(in-package #:ves-website/bench/build/compilers)

(defun pick-kinds (modes)
  (remove-if-not (lambda (kind) (member (kind-mode kind) modes :test #'string=)) *kinds*))

(defun build-for-this-machine (work-folder kind job &optional (rounds 1))
  (build-image work-folder (find-platform "x86-64") kind job rounds))

(defun write-ves-job (work-folder job main-file)
  "Gives the folder of the project."
  (let ((folder (merge-pathnames (format nil "ves-~a/" job) work-folder)))
    (write-job-project folder "LinuxX86_64" job main-file)

    folder))

(defun build-ves-job (work-folder job main-file)
  (build-program (write-ves-job work-folder job main-file)))
