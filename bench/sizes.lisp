;;;; Measures the size of the compiler, of its library and of a program that prints Hello, and
;;;; writes them to bench/numbers/sizes.json. The word is the folder for the program.

(defpackage #:ves-website/bench/sizes
  (:use #:common-lisp)
  (:import-from #:ves-website/bench/build/projects #:build-target-project)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text)
  (:import-from #:ves-website/builder/common/json #:make-object #:write-json)
  (:import-from #:ves-website/tools/running/commands #:run-or-stop)
  (:import-from #:ves-website/tools/running/ves-projects #:find-compiler)
  (:export #:main))

(in-package #:ves-website/bench/sizes)

(defparameter *library-folders* '("core" "stdlib" "targets" "boards" "chips"))

(defun count-bytes (path)
  (with-open-file (file path :element-type '(unsigned-byte 8))
    (file-length file)))

(defun build-hello (work-folder)
  (let ((program (build-target-project (merge-pathnames "hello/" work-folder)
                                       "LinuxX86_64"
                                       (list (cons "main.ves"
                                                   (read-text (locate "bench/start/hello.ves")))))))
    (unless (string= (run-or-stop (list program)) (format nil "Hello~%"))
      (error "the program does not print Hello"))

    program))

(defun measure-library ()
  "The bytes of all sources in the folders beside the build folder of the compiler."
  (let ((folder (uiop:pathname-parent-directory-pathname
                 (uiop:pathname-directory-pathname (truename (find-compiler))))))
    (loop for name in *library-folders*
          for places = (merge-pathnames (uiop:strcat name "/**/*.ves") folder)
          sum (reduce #'+ (mapcar #'count-bytes (directory places))))))

(defun main (words)
  (let* ((work-folder (uiop:ensure-directory-pathname (first words)))
         (compiler-size (count-bytes (find-compiler)))
         (library-size (measure-library))
         (hello-size (count-bytes (build-hello work-folder))))
    (format t "compiler ~:d, library ~:d, hello ~:d bytes~%" compiler-size library-size hello-size)

    (write-json (locate "bench/numbers/sizes.json")
                (make-object "compiler" compiler-size
                             "library" library-size
                             "hello" hello-size))

    t))
