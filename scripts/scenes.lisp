;;;; Darkens a scene when its code comes up, and gives the menu a ground when text runs under it.

(var scenes (select-all ".scene"))
(var header (select ".page-index .top"))
(var credit (select ".hero > .by"))

;; A scene is dark a little before its code comes up.
(var share-of-window 1.02)

(defun find-top (element)
  (@ (chain element (get-bounding-client-rect)) top))

(defun is-under-header (scene)
  (let ((middle (/ (@ header offset-height) 2))
        (box (chain scene (get-bounding-client-rect))))
    (and (< (@ box top) middle)
         (> (@ box bottom) middle))))

(defun is-bright-under-header (scene)
  (and (is-under-header scene)
       (not (has-class scene "deep"))))

(defun update-header ()
  (when header
    (let ((is-on-picture (chain scenes (some is-bright-under-header)))
          (is-credit-hidden (< (find-top credit) (@ header offset-height))))
      (toggle-class header "over" (and (> scroll-y 80) (not is-on-picture)))
      (toggle-class credit "gone" is-credit-hidden))))

(defun darken-scene (scene)
  "Measures on each step, since a jump over the code gives a watcher nothing to report."
  (let ((proof (select ".proof" scene)))
    (when proof
      (toggle-class scene "deep" (< (find-top proof) (* inner-height share-of-window))))))

(defun show-proof (entry)
  (when (@ entry is-intersecting)
    (add-class (@ entry target) "seen")
    (chain proof-watcher (unobserve (@ entry target)))))

(defun update-scenes ()
  (chain scenes (for-each darken-scene))
  (update-header))

(var proof-watcher (make-watcher show-proof root-margin "0px 0px -22% 0px"))

(add-class (@ document document-element) "moves")

(do-each (proof (select-all ".proof"))
  (chain proof-watcher (observe proof)))

(update-scenes)

(listen window "scroll" update-scenes (create passive t))
(listen window "resize" update-scenes)
