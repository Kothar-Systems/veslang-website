;;;; Tests that each picture is there, has a size and is not stretched.

(defpackage #:ves-website/tests/pictures
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser/browser-forms #:select-all)
  (:import-from #:ves-website/tests/browser/page #:*desktop* #:*phone* #:check-pages)
  (:export #:*tests*))

(in-package #:ves-website/tests/pictures)

;; The originals of the plane and the server give no more pixels for a screen of high density.
(defparameter *find-poor-pictures*
  '((var most-stretch 1.5)

    (defun load-picture (picture)
      "A picture loads once it is in view. One that is gone fails to decode."
      (chain picture (scroll-into-view (create block "center")))
      (chain picture (decode) (catch (lambda () nil))))

    (defun name-picture (picture)
      (or (chain picture current-src (split "/") (pop))
          (@ picture alt)))

    (defun describe-stretch (picture)
      (let ((box (find-box picture)))
        (chain (create-image-bitmap picture)
               (then (lambda (pixels)
                       (let ((stretch (max (/ (@ box width) (@ pixels width))
                                           (/ (@ box height) (@ pixels height)))))
                         (if (> stretch most-stretch)
                             (+ (name-picture picture) " is stretched "
                                (chain stretch (to-fixed 2)) " times")
                             nil)))))))

    (defun describe-picture (picture)
      (let ((box (find-box picture)))
        (if (or (not (@ picture natural-width)) (< (@ box width) 5) (< (@ box height) 5))
            (+ (name-picture picture) " is missing or has no size")
            (describe-stretch picture))))

    (defun check-pictures (pictures faults)
      "Takes one picture after the other, since each has to come into view."
      (let ((picture (chain pictures (shift))))
        (if picture
            (chain (load-picture picture)
                   (then (lambda () (describe-picture picture)))
                   (then (lambda (fault)
                           (when fault
                             (chain faults (push fault)))

                           (check-pictures pictures faults))))
            (chain *promise (resolve faults)))))

    (check-pictures (select-all "main img") (list))))

(defun check-every-picture (site)
  (check-pages site
               '("index.html" "why.html" "targets.html")
               (list *phone* *desktop*)
               *find-poor-pictures*))

(defparameter *tests* '(("each picture is there and sharp" . check-every-picture)))
