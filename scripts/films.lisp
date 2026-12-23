;;;; Plays each film while it is near the screen.

(var narrow (match-media "(max-width: 800px)"))
(var near-videos (new (*set)))
(var covering-films (new (*set)))

(defun pick-source (video)
  (if (@ narrow matches)
      (@ video dataset tall)
      (@ video dataset wide)))

(defun load-video (video)
  (setf (@ video src) (pick-source video))

  (listen video "playing" (lambda () (add-class video "on")) (create once t)))

(defun play-video (video)
  "A browser that saves power may refuse, and the still picture stays."
  (chain video (play) (catch (lambda () nil))))

(defun update-video (video)
  (if (and (chain near-videos (has video))
           (not (is-motion-reduced))
           (not (is-motion-halted)))
      (play-video video)
      (chain video (pause))))

(defun update-near-video (video is-near)
  (if is-near
      (chain near-videos (add video))
      (chain near-videos (delete video)))

  (when (and is-near (not (@ video src)) (not (is-motion-reduced)))
    (load-video video))

  (update-video video))

(defun note-near (entry)
  (let ((video (select "video" (@ entry target))))
    (when video
      (update-near-video video (@ entry is-intersecting)))))

(defun note-cover (entry)
  (if (> (@ entry intersection-ratio) 0.99)
      (chain covering-films (add (@ entry target)))
      (chain covering-films (delete (@ entry target))))

  (toggle-class (@ document body) "covered" (> (@ covering-films size) 0)))

(defun list-loaded-videos ()
  (select-all ".film video[src]"))

(defun change-sources ()
  (do-each (video (list-loaded-videos))
    (setf (@ video src) (pick-source video))
    (update-video video)))

(defun finish-saturn ()
  (let ((saturn (select ".sky")))
    (when saturn
      (do-each (animation (chain saturn (get-animations)))
        (chain animation (finish))))))

(defun update-motion ()
  (do-each (video (list-loaded-videos))
    (update-video video))

  (when (is-motion-halted)
    (finish-saturn)))

(var near-watcher (make-watcher note-near root-margin "25%"))
(var cover-watcher (make-watcher note-cover threshold (list 0.9 0.995 1)))

(do-each (film (select-all ".film"))
  (chain near-watcher (observe film))

  (unless (has-class film "globe")
    (chain cover-watcher (observe film))))

(listen narrow "change" change-sources)
(listen document "motionchange" update-motion)
