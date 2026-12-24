;;;; The names and the addresses of the modules and calls of the library.

(defpackage #:ves-website/builder/library/functions
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:register-groups-bind)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/json #:field #:read-json)
  (:import-from #:ves-website/builder/common/texts #:make-slug #:starts-with)
  (:export #:*books* #:find-call-address #:find-call-name #:name-module))

(in-package #:ves-website/builder/library/functions)

(defparameter *books* (read-json (locate "data/functions.json")))

(defun find-call-name (signature)
  "The name that an entry declares: of a type, a function or a value."
  (register-groups-bind (name) ("^(?:type )?([\\w:]+)" signature)
    (string-right-trim ":" name)))

(defun name-module (module)
  "The name of a module, with its chip where each chip has a module of that name."
  (let ((name (field module "name"))
        (chip (field module "chip")))
    (if (and chip (not (starts-with "Chips::" name)))
        (format nil "~a on the ~a" name chip)
        name)))

(defun name-place (module-name call)
  (format nil "~a ~a" module-name call))

(defun add-address (addresses place address)
  "Modules of several chips can share a name, and the first one keeps it."
  (unless (gethash place addresses)
    (setf (gethash place addresses) address)))

(defun add-module-addresses (addresses page module)
  (let ((name (field module "name"))
        (title (name-module module)))
    (add-address addresses (name-place name "") (format nil "~a#~a" page (make-slug title)))

    (loop for (signature) in (field module "entries")
          for call = (find-call-name signature)
          for slug = (make-slug (format nil "~a-~a" title call))
          do (add-address addresses (name-place name call) (format nil "~a#~a" page slug)))))

(defun list-call-addresses ()
  (let ((addresses (make-hash-table :test #'equal)))
    (dolist (book *books*)
      (dolist (module (field book "modules"))
        (add-module-addresses addresses (uiop:strcat (field book "slug") ".html") module)))

    addresses))

(defparameter *addresses* (list-call-addresses))

(defun find-call-address (module-name &optional (call ""))
  "The address of a call, or of its module when no call is given. NIL where no page has it."
  (gethash (name-place module-name call) *addresses*))
