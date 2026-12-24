;;;; Where the sources and the built files lie, and how to read and write them.

(defpackage #:ves-website/builder/common/files
  (:use #:common-lisp)
  (:export #:locate #:read-bytes #:read-text #:read-lines #:write-bytes #:write-text))

(in-package #:ves-website/builder/common/files)

(defparameter *root* (asdf:system-source-directory "ves-website"))

(defun locate (&rest words)
  "Joins the words into a path that starts at the folder of the website."
  (merge-pathnames (apply #'uiop:strcat words) *root*))

(defun read-text (path)
  (uiop:read-file-string path :external-format :utf-8))

(defun read-lines (path)
  (uiop:read-file-lines path :external-format :utf-8))

(defun read-bytes (path)
  (with-open-file (file path :element-type '(unsigned-byte 8))
    (let ((bytes (make-array (file-length file) :element-type '(unsigned-byte 8))))
      (read-sequence bytes file)

      bytes)))

(defun write-bytes (path bytes)
  (with-open-file (file path
                        :direction :output
                        :if-exists :supersede
                        :element-type '(unsigned-byte 8))
    (write-sequence bytes file)))

(defun write-text (path text)
  "Makes the folder of the file as well, if it is missing."
  (ensure-directories-exist path)

  (with-open-file (file path
                        :direction :output
                        :if-exists :supersede
                        :external-format :utf-8)
    (write-string text file))

  path)
