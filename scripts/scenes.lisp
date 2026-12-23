;;;; Darkens a scene when its code comes up, and gives the menu a ground when text runs under it.

(var scenes (select-all ".scene"))
(var header (select ".page-index .top"))
(var credit (select ".hero > .by"))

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

(defun darken-scene (entry)
  (let ((is-above (< (find-top (@ entry target)) 0))
        (scene (chain entry target (closest ".scene"))))
    (toggle-class scene "deep" (or (@ entry is-intersecting) is-above))))

(defun show-proof (entry)
  (when (@ entry is-intersecting)
    (add-class (@ entry target) "seen")
    (chain proof-watcher (unobserve (@ entry target)))))

(defun note-scenes (entries)
  (do-each (entry entries)
    (darken-scene entry))

  (update-header))

(var scene-watcher
     (new (*intersection-observer note-scenes (create root-margin "0px 0px 2% 0px"))))

(var proof-watcher (make-watcher show-proof root-margin "0px 0px -22% 0px"))

(add-class (@ document document-element) "moves")

(do-each (proof (select-all ".scene .proof"))
  (chain scene-watcher (observe proof)))

(do-each (proof (select-all ".proof"))
  (chain proof-watcher (observe proof)))

(listen window "scroll" update-header (create passive t))
