;;;; Serves the built site from a free port of this computer.

(defpackage #:ves-website/tests/browser/site-server
  (:use #:common-lisp)
  (:import-from #:hunchentoot
                #:*dispatch-table* #:acceptor-port #:create-folder-dispatcher-and-handler
                #:easy-acceptor #:header-out)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:export #:find-address #:start-server #:stop-server))

(in-package #:ves-website/tests/browser/site-server)

;; GitHub Pages lets a browser keep each file for this time.
(defparameter *cache-rule* "max-age=600")

(defun allow-cache (file content-type)
  (declare (ignore file content-type))
  (setf (header-out :cache-control) *cache-rule*))

(defun start-server ()
  (setf *dispatch-table*
        (list (create-folder-dispatcher-and-handler "/" (locate) nil #'allow-cache)))

  (hunchentoot:start (make-instance 'easy-acceptor
                                    :address "127.0.0.1"
                                    :port 0
                                    :access-log-destination nil
                                    :message-log-destination nil)))

(defun find-address (server)
  (format nil "http://127.0.0.1:~d/" (acceptor-port server)))

(defun stop-server (server)
  (hunchentoot:stop server))
