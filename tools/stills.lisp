;;;; Draws the still pictures of the globes, with the scripts and maps of the built front page.

(defpackage #:ves-website/tools/stills
  (:use #:common-lisp #:parenscript)
  (:import-from #:cl-base64 #:base64-string-to-usb8-array)
  (:import-from #:ves-website/builder/browser/browser-forms #:select)
  (:import-from #:ves-website/builder/common/files #:locate #:write-bytes)
  (:import-from #:ves-website/builder/common/texts #:split-at-first)
  (:import-from #:ves-website/tests/browser/devtools #:start-browser #:stop-browser)
  (:import-from #:ves-website/tests/browser/page
                #:close-page #:make-site #:make-size #:open-page #:run-forms #:scroll-to
                #:wait-until)
  (:import-from #:ves-website/tests/browser/site-server
                #:find-address #:start-server #:stop-server)
  (:export #:main))

(in-package #:ves-website/tools/stills)

(defparameter *globes* '("moon" "mars"))

;; A globe is 1.18 times as wide as the window is high, so this draws 1,400 pixels.
(defparameter *window* (make-size :width 1920 :height 1186))
(defparameter *quality* 0.72)

(defun draw-globe (page name)
  "The bytes of the picture. A canvas can only be read right after it was painted."
  (let ((address (run-forms page
                            `((chain window (dispatch-event (new (*event "resize"))))
                              (chain (select ,(uiop:strcat "#" name))
                                     (to-data-u-r-l "image/webp" ,*quality*))))))
    (base64-string-to-usb8-array (nth-value 1 (split-at-first "," address)))))

(defun save-globe (site name)
  (let ((page (open-page site "index.html" :size *window* :is-still t))
        (path (locate "web/img/" name "-still.webp")))
    (scroll-to page (uiop:strcat "#" name))
    (wait-until page `(select ,(uiop:strcat "#" name ".ready")))

    (write-bytes path (draw-globe page name))
    (close-page page)

    (format t "~a~%" (namestring path))))

(defun main (words)
  (declare (ignore words))
  (let ((server (start-server))
        (browser (start-browser)))
    (unwind-protect
         (dolist (name *globes*)
           (save-globe (make-site :browser browser :address (find-address server)) name))
      (stop-browser browser)
      (stop-server server))

    t))
