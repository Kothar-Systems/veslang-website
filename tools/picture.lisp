;;;; Takes a picture of one part of a built page. The words are the folder for the picture, the
;;;; page, the part as a selector, the size of the window such as 1350x800, and what to click first.

(defpackage #:ves-website/tools/picture
  (:use #:common-lisp #:parenscript)
  (:import-from #:cl-base64 #:base64-string-to-usb8-array)
  (:import-from #:ves-website/builder/browser-forms #:select)
  (:import-from #:ves-website/builder/files #:write-bytes)
  (:import-from #:ves-website/builder/json #:field #:make-object)
  (:import-from #:ves-website/builder/texts #:make-slug #:split-at-first)
  (:import-from #:ves-website/tests/browser #:start-browser #:stop-browser)
  (:import-from #:ves-website/tests/page
                #:click #:make-site #:make-size #:open-page #:rest-in-page #:run-forms
                #:send-to-page)
  (:import-from #:ves-website/tests/site-server #:find-address #:start-server #:stop-server)
  (:export #:main))

(in-package #:ves-website/tools/picture)

(defun read-size (text)
  (multiple-value-bind (width height) (split-at-first "x" text)
    (make-size :width (parse-integer width) :height (parse-integer height))))

(defun find-area (page part)
  "Where the part lies on the page, once its pictures have loaded."
  (run-forms page
             `((let ((element (select ,part)))
                 (chain element (scroll-into-view))

                 (chain document
                        fonts
                        ready
                        (then (lambda ()
                                (let ((box (chain element (get-bounding-client-rect))))
                                  (list (+ (@ box left) scroll-x)
                                        (+ (@ box top) scroll-y)
                                        (@ box width)
                                        (@ box height))))))))))

(defun take-picture (page part path)
  (destructuring-bind (x y width height) (find-area page part)
    (rest-in-page page 0.5)

    (let* ((area (make-object "x" x "y" y "width" width "height" height "scale" 1))
           (answer (send-to-page page "Page.captureScreenshot"
                                 "clip" area
                                 "captureBeyondViewport" t)))
      (write-bytes path (base64-string-to-usb8-array (field answer "data"))))))

(defun name-picture (folder name part size)
  (merge-pathnames (format nil "~a-~a.png" (make-slug (uiop:strcat name " " part)) size)
                   (uiop:ensure-directory-pathname folder)))

(defun main (words)
  (destructuring-bind (folder name part size &rest clicked-parts) words
    (let ((path (name-picture folder name part size))
          (server (start-server))
          (browser (start-browser)))
      (unwind-protect
           (let* ((site (make-site :browser browser :address (find-address server)))
                  (page (open-page site name :size (read-size size) :is-still t)))
             (dolist (clicked-part clicked-parts)
               (click page clicked-part))

             (take-picture page part path)
             (format t "~a~%" (namestring path)))
        (stop-browser browser)
        (stop-server server))

      t)))
