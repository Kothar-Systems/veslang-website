;;;; Draws the word, the seal and the favicon of Ves into web/logo/. data/letters.json holds the
;;;; outlines of the letters, which come from Geist Serif, in units of the font.

(defpackage #:ves-website/tools/logo
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate #:write-text)
  (:import-from #:ves-website/builder/common/json #:field #:read-json)
  (:import-from #:ves-website/builder/common/numbers #:format-fixed)
  (:import-from #:ves-website/builder/common/texts #:join-texts)
  (:import-from #:ves-website/builder/html/html #:element #:open-tag)
  (:export #:main))

(in-package #:ves-website/tools/logo)

(defparameter *letters* (read-json (locate "data/letters.json")))
(defparameter *ink* "#f4f5f2")
(defparameter *ground* "#07080a")
(defparameter *kern-ve* -100)
(defparameter *round-box* '(-500 -500 1000 1000))

(defparameter *seal-text* "THE LANGUAGE FOR EMBEDDED SYSTEMS")
(defparameter *text-radius* 351)
(defparameter *letter-scale* 0.112d0)
(defparameter *letter-spacing* 17)
(defparameter *word-space* 420)
(defparameter *star-drop* 42)

;; The part of the circle without text, in radians.
(defparameter *foot-gap* 0.4d0)

(defparameter *star-points*
  '((0 -25) (6 -6) (25 0) (6 6) (0 25) (-6 6) (-25 0) (-6 -6)))

(defun find-shape (letter)
  (field (field *letters* (string letter)) "shape"))

(defun find-width (letter)
  (field (field *letters* (string letter)) "width"))

(defun format-number (value)
  "The value with two digits behind the point at most."
  (let ((digits (string-right-trim "." (string-right-trim "0" (format-fixed (abs value) 2)))))
    (format nil "~:[~;-~]~a" (and (minusp value) (string/= digits "0")) digits)))

(defun close-empty (tag)
  "An element with nothing inside, as SVG writes it."
  (uiop:strcat (subseq tag 0 (1- (length tag))) "/>"))

(defun draw-shape (transform shape ink)
  (close-empty (open-tag "path" :transform transform :d shape :fill ink)))

(defun draw-ring (radius width ink)
  (close-empty (open-tag "circle" :r radius :fill "none" :stroke ink :stroke-width width)))

(defun draw-centred-v (scale ink)
  "A capital V with the middle of its shape at the origin."
  (let ((place (format nil "matrix(~a 0 0 -~:*~a ~a ~a)"
                       (format-number scale)
                       (format-number (* -341 scale))
                       (format-number (* 349 scale)))))
    (draw-shape place (find-shape #\V) ink)))

(defun measure-seal-letter (letter)
  (if (char= letter #\Space)
      (* *word-space* *letter-scale*)
      (+ (* (find-width letter) *letter-scale*) *letter-spacing*)))

(defun draw-seal-letter (letter width angle ink)
  "One letter with its foot on the circle, turned by an angle in radians from the top."
  (let ((turn (format nil "rotate(~a) translate(~a -~d)"
                      (format-number (/ (* angle 180) pi))
                      (format-number (- (/ (- width *letter-spacing*) 2)))
                      *text-radius*)))
    (element "g" (list :transform turn)
             (draw-shape "scale(0.112 -0.112)" (find-shape letter) ink))))

(defun draw-seal-text (ink)
  "The text on a circle, centred on the top."
  (let* ((widths (map 'list #'measure-seal-letter *seal-text*))
         (text-angle (- (* 2 pi) *foot-gap*))
         (width-angle (/ text-angle (reduce #'+ widths)))
         (start-angle (- (/ text-angle 2))))
    (loop for letter across *seal-text*
          for width in widths
          for letter-angle = (* width width-angle)
          unless (char= letter #\Space)
            collect (draw-seal-letter letter width (+ start-angle (/ letter-angle 2)) ink)
          do (incf start-angle letter-angle))))

(defun draw-star (ink)
  (let* ((height (+ *text-radius* *star-drop*))
         (points (loop for (across down) in *star-points*
                       collect (format nil "~d ~d" across (+ height down)))))
    (close-empty (open-tag "path" :d (format nil "M~aZ" (join-texts "L" points)) :fill ink))))

(defun draw-seal (ink)
  (list (draw-ring 488 14 ink)
        (draw-ring 462 4 ink)
        (draw-ring 318 7 ink)
        (draw-seal-text ink)
        (draw-star ink)
        (draw-centred-v 0.6d0 ink)))

(defun draw-favicon ()
  (list (close-empty (open-tag "circle" :r 500 :fill *ground*))
        (draw-ring 468 44 *ink*)
        (draw-centred-v 0.92d0 *ink*)))

(defun draw-word ()
  "The word Ves, and its width as a second value."
  (let ((right 0)
        (drawing '()))
    (loop for letter across "Ves"
          for place = (format nil "matrix(1 0 0 -1 ~d 0)" right)
          do (push (draw-shape place (find-shape letter) *ink*) drawing)
             (incf right (find-width letter))

             (when (char= letter #\V)
               (incf right *kern-ve*)))

    (values (nreverse drawing) right)))

(defun write-drawing (name drawing box)
  (write-text (locate "web/logo/" name)
              (format nil "~a~%"
                      (element "svg"
                               (list :xmlns "http://www.w3.org/2000/svg"
                                     "viewBox" (join-texts " " (mapcar #'format-number box)))
                               drawing))))

(defun main (words)
  (declare (ignore words))
  (multiple-value-bind (word right) (draw-word)
    (write-drawing "ves-word.svg" word (list 17 -712 (- right 17) 726)))

  (write-drawing "ves-seal.svg" (draw-seal *ink*) *round-box*)
  (write-drawing "ves-seal-dark.svg" (draw-seal *ground*) *round-box*)
  (write-drawing "favicon.svg" (draw-favicon) *round-box*)

  t)
