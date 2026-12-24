;;;; The 5,023 stars you can see without a telescope, from the Yale Bright Star Catalogue.

(var canvas (find-by-id "stars"))
(var gl (and canvas (chain canvas (get-context "webgl" (create antialias false)))))

(var program nil)

(var degree (/ pi 180))
(var degrees-in-a-second 0.22)
(var start-degrees 84)
(var lean-degrees -20)
(var bytes-of-a-star 6)
(var bytes-of-a-float 4)
(var floats-of-a-star 8)

;; At 3 pixels a second, 15 pictures a second look smooth.
(var milliseconds-of-a-picture 66)

;; The middle and the half axes of the planet and its rings, as shares of the picture.
(var wide-planet (list (list 0.501 0.434 0.114 0.227) (list 0.501 0.421 0.261 0.152)))
(var tall-planet (list (list 0.524 0.408 0.2 0.148) (list 0.524 0.396 0.464 0.106)))

(var saturn (select ".sky"))
(var narrow (match-media "(max-width: 800px)"))
(var view (create count 0 width 0 height 0))
(var last-picture (create time 0 scroll -1))

(defun find-uniform (name)
  (chain gl (get-uniform-location program name)))

(defun limit-share (share)
  (max 0 (min 1 share)))

(defun mix-colour (index)
  (let ((warmth (limit-share (/ (+ index 0.2) 1.8))))
    (list (/ (+ 198 (* 57 (min 1 (* warmth 1.6)))) 255)
          (/ (+ 214 (* 14 (- 1 (* 2 (abs (- warmth 0.4)))))) 255)
          (/ (- 255 (* 75 (max 0 (- warmth 0.25)))) 255))))

(defun find-place (right up)
  (list (* (cos up) (cos right))
        (sin up)
        (* (cos up) (sin right))))

(defun find-look (magnitude)
  "The size and the light of a star."
  (list (max 0.8 (- 3.4 (* magnitude 0.46)))
        (max 0.3 (min 1 (- 1.2 (* magnitude 0.15))))))

(defun read-star (bytes start)
  (let ((right (* (/ (chain bytes (get-uint16 start t)) 65535) 360 degree))
        (up (* (/ (chain bytes (get-int16 (+ start 2) t)) 32767) 90 degree))
        (magnitude (- (/ (chain bytes (get-uint8 (+ start 4))) 30) 2))
        (colour-index (- (/ (chain bytes (get-uint8 (+ start 5))) 80) 0.5)))
    (chain (find-place right up)
           (concat (find-look magnitude) (mix-colour colour-index)))))

(defun read-stars (buffer)
  (let ((bytes (new (*data-view buffer)))
        (stars (list)))
    (loop for start from 0 below (@ bytes byte-length) by bytes-of-a-star
          do (chain stars (push (read-star bytes start))))

    (new (*float32-array (chain stars (flat))))))

(defun join-attribute (name size start)
  (let ((place (chain gl (get-attrib-location program name))))
    (chain gl (enable-vertex-attrib-array place))
    (chain gl (vertex-attrib-pointer place
                                     size
                                     (@ gl +float+)
                                     false
                                     (* floats-of-a-star bytes-of-a-float)
                                     (* start bytes-of-a-float)))))

(defun upload-stars (stars)
  (setf (@ view count) (/ (length stars) floats-of-a-star))

  (chain gl (bind-buffer (@ gl +array_buffer+) (chain gl (create-buffer))))
  (chain gl (buffer-data (@ gl +array_buffer+) stars (@ gl +static_draw+)))

  (join-attribute "place" 3 0)
  (join-attribute "look" 2 3)
  (join-attribute "tint" 3 5))

(defun fit-canvas ()
  (let ((dots (min (or device-pixel-ratio 1) 2))
        (width (@ canvas client-width))
        (height (@ canvas client-height)))
    (setf (@ view width) width
          (@ view height) height
          (@ canvas width) (round (* width dots))
          (@ canvas height) (round (* height dots)))

    (chain gl (viewport 0 0 (@ canvas width) (@ canvas height)))
    (chain gl (uniform2f (find-uniform "span") width height))
    (chain gl (uniform1f (find-uniform "dots") dots))
    (chain gl (uniform1f (find-uniform "scale") (* (max width height) 0.62)))))

(defun place-oval (box oval)
  (destructuring-bind (left top width height) oval
    (list (+ (@ box left) (* left (@ box width)))
          (+ (@ box top) (* top (@ box height)))
          (* width (@ box width))
          (* height (@ box height)))))

(defun place-planet ()
  "Stars behind the planet stay dark, so the shader has to know where it is."
  (if saturn
      (let ((box (chain saturn (get-bounding-client-rect)))
            (ovals (if (@ narrow matches) tall-planet wide-planet)))
        (chain ovals (flat-map (lambda (oval) (place-oval box oval)))))
      (new (*float32-array 8))))

(defun set-angle (name angle)
  (chain gl (uniform2f (find-uniform name) (cos angle) (sin angle))))

(defun paint-sky (seconds)
  (set-angle "turn" (* (- start-degrees (* seconds degrees-in-a-second)) degree))
  (set-angle "lean" (* (- lean-degrees (* (/ scroll-y (@ view height)) 1.4)) degree))
  (chain gl (uniform4fv (find-uniform "planet") (place-planet)))

  (chain gl (clear (@ gl +color_buffer_bit+)))
  (chain gl (draw-arrays (@ gl +points+) 0 (@ view count))))

(defun is-picture-due (now)
  (let ((is-covered (has-class (@ document body) "covered"))
        (is-late (> (- now (@ last-picture time)) milliseconds-of-a-picture))
        (is-moved (/= scroll-y (@ last-picture scroll))))
    (and (not is-covered)
         (not (is-motion-halted))
         (or is-late is-moved))))

(defun run-sky (now)
  (when (is-picture-due now)
    (setf (@ last-picture time) now
          (@ last-picture scroll) scroll-y)

    (paint-sky (/ now 1000)))

  (request-animation-frame run-sky))

(defun refit-sky ()
  (fit-canvas)
  (paint-sky (/ (chain performance (now)) 1000)))

(defun prepare-sky ()
  "Gives false when the browser can't build the shaders."
  (setf program (build-program gl (read-shader "stars.vert") (read-shader "stars.frag")))

  (when program
    (chain gl (use-program program))
    (chain gl (enable (@ gl +blend+)))
    (chain gl (blend-func (@ gl +one+) (@ gl +one_minus_src_alpha+))))

  (*boolean program))

(defun show-stars (stars)
  "The graphics chip may have gone away while the stars were on their way."
  (unless (chain gl (is-context-lost))
    (upload-stars stars)
    (refit-sky)
    (add-class canvas "ready")))

(defun fetch-stars ()
  (chain (fetch (@ canvas dataset src))
         (then (lambda (answer) (chain answer (array-buffer))))
         (then read-stars)))

(defun draw-again ()
  (when (prepare-sky)
    (chain (fetch-stars) (then show-stars))))

(defun start-turning ()
  (listen window "resize" refit-sky)

  (when (and has-graphics-chip (not (is-motion-reduced)))
    (request-animation-frame run-sky)))

(defun start-sky ()
  (follow-graphics-chip canvas (lambda () (setf (@ view count) 0)) draw-again)

  (chain (fetch-stars)
         (then (lambda (stars)
                 (show-stars stars)
                 (start-turning)))))

(when (and gl (prepare-sky))
  (start-sky))
