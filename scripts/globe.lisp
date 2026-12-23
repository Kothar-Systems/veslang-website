;;;; Mars and the Moon turning, from the maps their probes made.

(var globes
     (create mars (create start 0.28
                          gamma 1.9
                          gain 2.3
                          rim (list 0.34 0.23 0.165)
                          glow (list 0.26 0.196 0.158))
             moon (create start 0.02
                          gamma 2
                          gain 1.5
                          rim (list 0 0 0)
                          glow (list 0 0 0))))

(var seconds-of-a-turn 170)
(var widest-small-map 900)

;; One triangle that is larger than the canvas covers all of it.
(var corners (new (*float32-array (list -1 -1 3 -1 -1 3))))

(defun find-uniform (globe name)
  (chain globe gl (get-uniform-location (@ globe program) name)))

(defun set-look (globe)
  (let ((gl (@ globe gl))
        (look (@ globe look)))
    (chain gl (uniform1f (find-uniform globe "gamma") (@ look gamma)))
    (chain gl (uniform1f (find-uniform globe "gain") (@ look gain)))
    (chain gl (uniform3fv (find-uniform globe "rimColour") (@ look rim)))
    (chain gl (uniform3fv (find-uniform globe "glowColour") (@ look glow)))))

(defun upload-corners (globe)
  (let* ((gl (@ globe gl))
         (corner (chain gl (get-attrib-location (@ globe program) "corner"))))
    (chain gl (bind-buffer (@ gl +array_buffer+) (chain gl (create-buffer))))
    (chain gl (buffer-data (@ gl +array_buffer+) corners (@ gl +static_draw+)))

    (chain gl (enable-vertex-attrib-array corner))
    (chain gl (vertex-attrib-pointer corner 2 (@ gl +float+) false 0 0))))

(defun set-map-rule (gl rule value)
  (chain gl (tex-parameteri (@ gl +texture_2d+) rule value)))

(defun upload-map (gl picture)
  (chain gl (bind-texture (@ gl +texture_2d+) (chain gl (create-texture))))
  (chain gl (tex-image2-d (@ gl +texture_2d+)
                          0
                          (@ gl +rgb+)
                          (@ gl +rgb+)
                          (@ gl +unsigned_byte+)
                          picture))
  (chain gl (generate-mipmap (@ gl +texture_2d+)))

  (set-map-rule gl (@ gl +texture_wrap_s+) (@ gl +repeat+))
  (set-map-rule gl (@ gl +texture_wrap_t+) (@ gl +clamp_to_edge+))
  (set-map-rule gl (@ gl +texture_min_filter+) (@ gl +linear_mipmap_linear+)))

(defun pick-map (canvas)
  (if (> (* (@ canvas client-width) (or device-pixel-ratio 1)) widest-small-map)
      (@ canvas dataset big)
      (@ canvas dataset small)))

(defun fetch-map (canvas)
  (chain (fetch (pick-map canvas))
         (then (lambda (answer) (chain answer (blob))))
         (then (lambda (bytes) (create-image-bitmap bytes)))))

(defun fit-canvas (globe)
  (let* ((canvas (@ globe canvas))
         (side (round (* (@ canvas client-width) (min (or device-pixel-ratio 1) 2)))))
    (setf (@ canvas width) side
          (@ canvas height) side)

    (chain globe gl (viewport 0 0 side side))
    (chain globe gl (uniform1f (find-uniform globe "pixel") (/ 2.5 side)))))

(defun paint-globe (globe seconds)
  (let ((gl (@ globe gl))
        (turn (+ (@ globe look start) (/ seconds seconds-of-a-turn))))
    (chain gl (uniform1f (find-uniform globe "turn") turn))
    (chain gl (draw-arrays (@ gl +triangles+) 0 3))))

(defun run-globe (globe now)
  (setf (@ globe is-running) (and (@ globe is-near) (@ globe is-ready)))

  (when (@ globe is-running)
    (unless (is-motion-halted)
      (paint-globe globe (/ now 1000)))

    (request-animation-frame (lambda (later) (run-globe globe later)))))

(defun start-turning (globe)
  (when (and has-graphics-chip (not (is-motion-reduced)))
    (request-animation-frame (lambda (now) (run-globe globe now)))))

(defun show-map (globe picture)
  (upload-map (@ globe gl) picture)
  (chain picture (close))
  (setf (@ globe is-ready) t)

  (fit-canvas globe)
  (paint-globe globe 0)
  (add-class (@ globe canvas) "ready")

  (start-turning globe))

(defun load-globe (globe)
  (setf (@ globe is-asked) t)

  (chain (fetch-map (@ globe canvas))
         (then (lambda (picture) (show-map globe picture)))))

(defun note-near (globe is-near)
  (setf (@ globe is-near) is-near)

  (cond ((and is-near (not (@ globe is-asked)))
         (load-globe globe))

        ((and is-near (@ globe is-ready) (not (@ globe is-running)))
         (start-turning globe))))

(defun refit-globe (globe)
  (when (@ globe is-ready)
    (fit-canvas globe)
    (paint-globe globe (/ (chain performance (now)) 1000))))

(defun make-globe (canvas)
  "Gives null when the browser has no WebGL."
  (let* ((gl (chain canvas (get-context "webgl" (create antialias t premultiplied-alpha t))))
         (program (and gl (build-program gl
                                         (read-shader "globe.vert")
                                         (read-shader "globe.frag")))))
    (if program
        (create canvas canvas
                gl gl
                program program
                look (getprop globes (@ canvas id))
                is-near false
                is-asked false
                is-ready false
                is-running false)
        nil)))

(defun start-globe (globe)
  (chain globe gl (use-program (@ globe program)))
  (upload-corners globe)
  (set-look globe)

  (let ((watcher (make-watcher (lambda (entry) (note-near globe (@ entry is-intersecting)))
                               root-margin "60%")))
    (chain watcher (observe (@ globe canvas))))

  (listen window "resize" (lambda () (refit-globe globe))))

(do-each (canvas (select-all ".globe canvas"))
  (let ((globe (make-globe canvas)))
    (when globe
      (start-globe globe))))
