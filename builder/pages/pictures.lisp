;;;; The pictures and films of the pages, each with its credit.

(defpackage #:ves-website/builder/pages/pictures
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:register-groups-bind)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/json #:field #:read-json)
  (:import-from #:ves-website/builder/common/texts #:holds)
  (:import-from #:ves-website/builder/html/html #:element #:escape-quoted #:open-tag)
  (:export #:credit-picture #:show-film #:show-globe #:show-picture))

(in-package #:ves-website/builder/pages/pictures)

(defparameter *credits* (read-json (locate "web/film/credits.json")))
(defparameter *phone* "(max-width: 800px)")

(defun read-last-number (address)
  (register-groups-bind (number) ("([^/]+)/*$" address)
    number))

(defun name-maker (credit)
  "Films from Pexels name the site too, and a film there may have no name on it."
  (let ((maker (escape-quoted (field credit "by")))
        (page (field credit "page")))
    (cond ((not (holds "pexels.com" page)) maker)
          ((string= maker "") (format nil "Pexels video ~a" (read-last-number page)))
          (t (format nil "by ~a, Pexels" maker)))))

(defun credit-picture (name)
  (let ((credit (field *credits* name)))
    (element "p" '(:class "by")
             (element "a" (list :href (field credit "page")) (name-maker credit)))))

(defun read-width (path)
  "The width at the end of the name of a cut, or NIL for one that has another ending."
  (register-groups-bind (width) ("-(\\d+)$" (pathname-name path))
    (parse-integer width)))

(defun list-widths (name)
  "The widths in pixels that a picture was cut at, smallest first."
  (let ((cuts (directory (locate "web/img/" name "-*.avif"))))
    (sort (remove nil (mapcar #'read-width cuts)) #'<)))

(defun list-cuts (image name)
  (format nil "~{~a~^, ~}"
          (loop for width in (list-widths name)
                collect (format nil "~a-~d.avif ~:*~dw" image width))))

(defun show-picture (name about)
  (let ((image (uiop:strcat "web/img/" name)))
    (element "div" '(:class "film")
             (element "picture" nil
                      (open-tag "source"
                                :type "image/avif"
                                :media *phone*
                                :srcset (uiop:strcat image "-narrow.avif"))
                      (open-tag "source"
                                :type "image/avif"
                                :srcset (list-cuts image name)
                                :sizes "100vw")
                      (open-tag "img" :src (uiop:strcat image "-1920.webp") :alt about))
             (credit-picture name))))

(defun show-globe (name about)
  "The still picture stays when the browser can't draw the canvas above it."
  (let ((image (uiop:strcat "web/img/" name)))
    (element "div" (list :class (uiop:strcat "film globe " name))
             (element "div" (list :class "disc" :role "img" :aria-label about)
                      (open-tag "img"
                                :src (uiop:strcat image "-still.webp")
                                :alt ""
                                :loading "lazy")
                      (element "canvas"
                               (list :id name
                                     :data-big (uiop:strcat image "-map-4096.avif")
                                     :data-small (uiop:strcat image "-map-2048.avif"))))
             (credit-picture name))))

(defun show-film (name about)
  (let ((film (uiop:strcat "web/film/" name)))
    (element "div" '(:class "film")
             (element "video"
                      (list :muted t
                            :loop t
                            :playsinline t
                            :preload "none"
                            :aria-hidden "true"
                            :data-wide (uiop:strcat film ".mp4")
                            :data-tall (uiop:strcat film "-tall.mp4")))
             (element "picture" nil
                      (open-tag "source"
                                :media *phone*
                                :srcset (uiop:strcat film "-tall.webp"))
                      (open-tag "img"
                                :src (uiop:strcat film ".webp")
                                :alt about
                                :loading "lazy"))
             (credit-picture name))))
