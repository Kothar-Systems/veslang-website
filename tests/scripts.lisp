;;;; Tests that no script fails and no file is missing on any page.

(defpackage #:ves-website/tests/scripts
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/json #:field)
  (:import-from #:ves-website/tests/browser/devtools #:take-event)
  (:import-from #:ves-website/tests/browser/page
                #:ask #:close-page #:open-tab #:page-browser #:page-session #:rest-in-page
                #:send-to-page #:site-address #:site-browser #:visit)
  (:import-from #:ves-website/tests/browser/site-pages #:*all-pages*)
  (:export #:*tests*))

(in-package #:ves-website/tests/scripts)

(defparameter *missing* 400)

(defun list-events (page method)
  (loop for facts = (take-event (page-browser page) method (page-session page))
        while facts
        collect facts))

(defun list-script-faults (page)
  (loop for facts in (list-events page "Runtime.exceptionThrown")
        for details = (field facts "exceptionDetails")
        collect (field (field details "exception") "description" (field details "text"))))

(defun list-missing-files (page)
  (loop for facts in (list-events page "Network.responseReceived")
        for response = (field facts "response")
        when (>= (field response "status") *missing*)
          collect (format nil "~d for ~a" (field response "status") (field response "url"))))

(defun check-page (site name)
  (let ((page (open-tab (site-browser site))))
    (send-to-page page "Network.enable")
    (visit page (uiop:strcat (site-address site) name))
    (ask page '(scroll-to 0 100000))
    (rest-in-page page 0.15)

    (let ((faults (append (list-script-faults page) (list-missing-files page))))
      (close-page page)

      (loop for fault in faults
            collect (format nil "~a: ~a" name fault)))))

(defun check-every-page (site)
  (loop for name in *all-pages*
        append (check-page site name)))

(defparameter *tests*
  '(("every page runs its scripts and finds its files" . check-every-page)))
