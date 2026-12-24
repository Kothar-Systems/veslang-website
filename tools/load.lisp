;;;; Loads every Lisp file of the website, so that none asks for something that is gone.

(defpackage #:ves-website/tools/load
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:export #:main))

(in-package #:ves-website/tools/load)

;; The files in scripts/ and pages/ hold no packages. A build of the site reads them.
(defparameter *folders* '("builder" "tools" "cases" "bench" "tests"))

(defun name-system (path)
  "The name of a file as ASDF knows it, such as ves-website/tools/load."
  (let ((name (uiop:unix-namestring (enough-namestring path (locate)))))
    (format nil "ves-website/~a" (subseq name 0 (- (length name) (length ".lisp"))))))

(defun list-systems ()
  (loop for folder in *folders*
        append (mapcar #'name-system (directory (locate folder "/**/*.lisp")))))

(defun find-fault (system)
  "What goes wrong when the file loads, or NIL."
  (handler-case (progn
                  (ql:quickload system :silent t)
                  nil)
    (error (fault)
      (format nil "~a: ~a" system fault))))

(defun main (words)
  (declare (ignore words))
  (let* ((systems (list-systems))
         (faults (remove nil (mapcar #'find-fault systems))))
    (format t "~{~a~%~}~d files, ~d that don't load~%" faults (length systems) (length faults))

    (null faults)))
