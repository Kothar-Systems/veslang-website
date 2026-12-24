;;;; The Ves programs in files, each with the stop that the page showing it asks for.

(defpackage #:ves-website/tools/listings/page-programs
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text)
  (:import-from #:ves-website/builder/common/texts #:trim-line-ends)
  (:import-from #:ves-website/builder/pages/parts #:read-page)
  (:import-from #:ves-website/tools/listings/guide-listings #:make-listing)
  (:export #:find-page-programs))

(in-package #:ves-website/tools/listings/page-programs)

(defun is-ves-part (form)
  (and (symbolp (first form))
       (string-equal (first form) "ves")))

(defun list-ves-parts (form)
  "Every list inside of the form that shows a file, such as (ves \"nonce.ves\" :mark \"3\")."
  (cond ((atom form) '())
        ((is-ves-part form) (list form))
        (t (loop for part in form
                 append (list-ves-parts part)))))

(defun read-ves-parts ()
  (loop for path in (directory (locate "pages/*.lisp"))
        append (list-ves-parts (read-page (pathname-name path)))))

(defun find-stop (ves-parts file)
  "The option of the part that shows the file, such as stop=V0501:4."
  (loop for (nil shown-file . settings) in ves-parts
        for stop = (getf settings :stop)
        when (and stop (string= shown-file file))
          return (uiop:strcat "stop=" stop)))

(defun find-page-programs ()
  "A listing for each program, whose options are empty when it builds."
  (let ((ves-parts (read-ves-parts))
        (paths (directory (locate "programs/**/*.ves"))))
    (loop for path in (sort paths #'string< :key #'namestring)
          for file = (file-namestring path)
          collect (make-listing :name file
                                :options (or (find-stop ves-parts file) "")
                                :source (trim-line-ends (read-text path))))))
