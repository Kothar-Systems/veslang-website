;;;; Tests the Moon and the stars when the graphics chip is reset or missing.

(defpackage #:ves-website/tests/recovery
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser/browser-forms #:do-each #:listen #:select)
  (:import-from #:ves-website/builder/common/json #:make-object)
  (:import-from #:ves-website/tests/browser/devtools #:send-command)
  (:import-from #:ves-website/tests/browser/page
                #:add-script #:ask #:open-page #:open-tab #:run-forms #:scroll-to #:site-address
                #:site-browser #:visit #:wait-until)
  (:import-from #:ves-website/tests/browser/page-tools #:*page-tools*)
  (:import-from #:ves-website/tests/faults #:compare #:expect)
  (:export #:*tests*))

(in-package #:ves-website/tests/recovery)

(defparameter *fewest-lit-pixels* 500)

;; A drawing can only be read right after it was painted, and a new size paints it at once.
(defparameter *read-pixels*
  '((defun read-pixels (canvas)
      (chain window (dispatch-event (new (*event "resize"))))

      (let* ((gl (chain canvas (get-context "webgl")))
             (width (@ canvas width))
             (height (@ canvas height))
             (pixels (new (*uint8-array (* width height 4)))))
        (chain gl (read-pixels 0 0 width height (@ gl +rgba+) (@ gl +unsigned_byte+) pixels))

        pixels))))

(defun read-disc (page)
  "How much the Moon covers in its middle and in a corner of its square, from 0 to 255."
  (run-forms page
             `(,@*read-pixels*
               (let* ((canvas (select "#moon"))
                      (pixels (read-pixels canvas))
                      (side (@ canvas width))
                      (half (floor (/ side 2))))
                 (list (aref pixels (+ (* 4 (+ (* half side) half)) 3))
                       (aref pixels 3))))))

(defun count-lit-pixels (page)
  (run-forms page
             `(,@*read-pixels*
               (@ (chain (read-pixels (select "#stars"))
                         (filter (lambda (value) (> value 60))))
                  length))))

(defun check-drawings (page)
  (append (compare "the Moon in its middle and in a corner" (read-disc page) '(255 0))
          (expect (> (count-lit-pixels page) *fewest-lit-pixels*) "the sky has no stars")))

(defun is-visible-in (page selector)
  (ask page `(is-visible (select ,selector))))

(defun wait-for-drawings (page)
  (wait-until page '(and (select "#moon.ready") (select "#stars.ready"))))

(defparameter *count-returns*
  '((setf (@ window return-count) 0)

    (do-each (canvas (list (select "#moon") (select "#stars")))
      (listen canvas "webglcontextrestored" (lambda () (incf (@ window return-count)))))))

(defun crash-graphics (site page)
  "Comes back once both canvases may draw again."
  (run-forms page *count-returns*)
  (send-command (site-browser site) "Browser.crashGpuProcess" (make-object))
  (wait-until page '(= (@ window return-count) 2)))

(defun check-reset (site)
  (let ((page (open-page site "index.html")))
    (scroll-to page "#thruster")
    (wait-for-drawings page)

    (let ((faults-before (check-drawings page)))
      (crash-graphics site page)
      (wait-for-drawings page)

      (append faults-before (check-drawings page)))))

;; A browser paints a canvas white or grey once it has lost what was drawn there.
(defparameter *lose-drawings*
  '((do-each (canvas (list (select "#moon") (select "#stars")))
      (chain canvas
             (get-context "webgl")
             (get-extension "WEBGL_lose_context")
             (lose-context)))))

(defun check-loss (site)
  (let ((page (open-page site "index.html")))
    (scroll-to page "#thruster")
    (wait-for-drawings page)
    (run-forms page *lose-drawings*)
    (wait-until page '(not (or (select "#moon.ready") (select "#stars.ready"))))

    (append (expect (not (is-visible-in page "#moon")) "the empty canvas covers the Moon")
            (expect (not (is-visible-in page "#stars")) "the empty sky covers the page")
            (expect (is-visible-in page "#thruster .disc img") "the still Moon is hidden"))))

;; The mean difference of two bytes of colour. Scaling and compression leave 2.5, and a globe that
;; is turned by a few degrees gives 3.9 or more.
(defparameter *largest-difference* 3)

(defparameter *measure-difference*
  '((var side 64)

    (defun read-small (picture)
      (let* ((canvas (new (*offscreen-canvas side side)))
             (paper (chain canvas (get-context "2d"))))
        (setf (@ paper image-smoothing-quality) "high")
        (chain paper (draw-image picture 0 0 side side))

        (@ (chain paper (get-image-data 0 0 side side)) data)))

    (defun measure-difference (canvas picture)
      (chain window (dispatch-event (new (*event "resize"))))

      (let ((drawn (read-small canvas))
            (still (read-small picture))
            (sum 0))
        (dotimes (place (length drawn))
          (incf sum (abs (- (aref drawn place) (aref still place)))))

        (/ sum (length drawn))))))

(defun measure-still (page name)
  (let ((canvas (uiop:strcat "#" name))
        (picture (format nil ".~a .disc img" name)))
    (scroll-to page canvas)
    (wait-until page `(and (select ,(uiop:strcat canvas ".ready"))
                           (@ (select ,picture) complete)))

    (run-forms page
               `(,@*measure-difference*
                 (measure-difference (select ,canvas) (select ,picture))))))

(defun check-stills (site)
  (loop with page = (open-page site "index.html" :is-still t)
        for name in '("moon" "mars")
        for difference = (measure-still page name)
        append (expect (< difference *largest-difference*)
                       "~a differs from its still picture by ~,2f" name difference)))

(defparameter *refuse-drawings*
  '((setf (@ *html-canvas-element prototype get-context) (lambda () nil))))

(defun check-still-moon (site)
  (let ((page (open-tab (site-browser site))))
    (add-script page *page-tools*)
    (add-script page *refuse-drawings*)
    (visit page (uiop:strcat (site-address site) "index.html"))

    (scroll-to page "#thruster")
    (wait-until page '(@ (select "#thruster .disc img") complete))

    (append (expect (plusp (ask page '(@ (select "#thruster .disc img") natural-width)))
                    "the still Moon is missing")
            (expect (is-visible-in page "#thruster .disc img") "the still Moon is hidden")
            (expect (not (is-visible-in page "#moon")) "the empty canvas covers the Moon"))))

(defparameter *tests*
  '(("the Moon and the stars come back after a reset of the graphics chip" . check-reset)
    ("a drawing that is lost disappears at once" . check-loss)
    ("each globe begins to turn where its still picture stands" . check-stills)
    ("a browser that can't draw shows a still Moon" . check-still-moon)))
