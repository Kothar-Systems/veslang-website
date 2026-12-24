;;;; Measures a program whose job does nothing, in Ves and in C, and writes the bytes to
;;;; bench/numbers/fixed_part.json. The word is the folder for the programs.

(defpackage #:ves-website/bench/fixed-part
  (:use #:common-lisp)
  (:import-from #:ves-website/bench/build/builds
                #:*kinds* #:build-image #:build-start #:name-kind)
  (:import-from #:ves-website/bench/build/image-size #:read-loaded-size)
  (:import-from #:ves-website/bench/build/platforms #:find-platform)
  (:import-from #:ves-website/bench/build/projects #:build-program #:write-job-project)
  (:import-from #:ves-website/bench/instructions #:*platforms*)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/json #:make-object #:write-json)
  (:export #:main))

(in-package #:ves-website/bench/fixed-part)

(defparameter *job* "nothing")
(defparameter *small-c* (find "C GCC -Os" *kinds* :key #'name-kind :test #'string=))

(defun measure-ves (work-folder target)
  (let ((folder (merge-pathnames (format nil "ves-~a/" target) work-folder)))
    (write-job-project folder target *job*)

    (read-loaded-size (build-program folder))))

(defun measure-c (work-folder platform-name)
  (let ((platform (find-platform platform-name)))
    (build-start work-folder platform 1)

    (read-loaded-size (build-image work-folder platform *small-c* *job*))))

(defun measure-platform (work-folder platform-name target)
  (let ((ves-size (measure-ves work-folder target))
        (c-size (measure-c work-folder platform-name)))
    (format t "~a: Ves ~:d, C ~:d bytes~%" platform-name ves-size c-size)

    (make-object "Ves" ves-size "C" c-size)))

(defun main (words)
  (let ((work-folder (uiop:ensure-directory-pathname (first words))))
    (write-json (locate "bench/numbers/fixed_part.json")
                (apply #'make-object
                       (loop for (platform-name target) in *platforms*
                             collect platform-name
                             collect (measure-platform work-folder platform-name target))))

    t))
