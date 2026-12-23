;;;; The Ves programs in files, each with the stop that the page showing it asks for.

(defpackage #:ves-website/tools/page-programs
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:quote-meta-chars #:register-groups-bind)
  (:import-from #:ves-website/builder/files #:locate #:read-text)
  (:import-from #:ves-website/builder/texts #:trim-line-ends)
  (:import-from #:ves-website/tools/guide-listings #:make-listing)
  (:export #:find-page-programs))

(in-package #:ves-website/tools/page-programs)

(defun read-pages ()
  (apply #'uiop:strcat (mapcar #'read-text (directory (locate "pages/*.html")))))

(defun find-stop (pages file)
  "The option of the mark that shows the file, such as stop=V0501:4."
  (let ((mark (format nil "\\{\\{ves ~a[^}]*(stop=\\S+?)\\}" (quote-meta-chars file))))
    (register-groups-bind (stop) (mark pages)
      stop)))

(defun find-page-programs ()
  "A listing for each program, whose options are empty when it builds."
  (let ((pages (read-pages))
        (paths (directory (locate "programs/**/*.ves"))))
    (loop for path in (sort paths #'string< :key #'namestring)
          for file = (file-namestring path)
          collect (make-listing :name file
                                :options (or (find-stop pages file) "")
                                :source (trim-line-ends (read-text path))))))
