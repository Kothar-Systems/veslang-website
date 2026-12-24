;;;; Builds a WebGL program out of its two shaders, and follows what happens to the graphics chip.

(defun find-graphics-chip ()
  (let ((canvas (chain document (create-element "canvas"))))
    (*boolean (chain canvas (get-context "webgl"
                                         (create fail-if-major-performance-caveat t))))))

(defun attach-shader (gl program kind source)
  (let ((shader (chain gl (create-shader kind))))
    (chain gl (shader-source shader source))
    (chain gl (compile-shader shader))
    (chain gl (attach-shader program shader))))

(defun build-program (gl vertex-source fragment-source)
  "Gives null when the browser can't build it."
  (let ((program (chain gl (create-program))))
    (attach-shader gl program (@ gl +vertex_shader+) vertex-source)
    (attach-shader gl program (@ gl +fragment_shader+) fragment-source)
    (chain gl (link-program program))

    (if (chain gl (get-program-parameter program (@ gl +link_status+)))
        program
        nil)))

(defun follow-graphics-chip (canvas forget-drawing draw-again)
  "A reset of the chip empties a canvas. It comes back only for a page that prevents the default."
  (listen canvas "webglcontextlost" (lambda (event)
                                      (chain event (prevent-default))
                                      (remove-class canvas "ready")
                                      (forget-drawing)))

  (listen canvas "webglcontextrestored" draw-again))

(var has-graphics-chip (find-graphics-chip))

(share build-program follow-graphics-chip has-graphics-chip)
