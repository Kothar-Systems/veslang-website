;;;; The switch that stops all motion, and what the reader's system asks for.

(var button (select ".halt"))

(defun is-motion-reduced ()
  (@ (match-media "(prefers-reduced-motion: reduce)") matches))

(defun is-motion-halted ()
  (has-class (@ document document-element) "halted"))

(defun set-motion (is-halted)
  (toggle-class (@ document document-element) "halted" is-halted)
  (setf (@ button text-content) (if is-halted "Start the motion" "Stop the motion"))

  (chain document (dispatch-event (new (*event "motionchange")))))

(defun switch-motion ()
  (let ((is-halted (not (is-motion-halted))))
    (chain local-storage (set-item "halted" (if is-halted "yes" "")))
    (set-motion is-halted)))

(defun restore-motion ()
  (set-motion (= (chain local-storage (get-item "halted")) "yes")))

(share is-motion-reduced is-motion-halted)

(when (and button (not (is-motion-reduced)))
  (setf (@ button hidden) false)

  (listen button "click" switch-motion)
  (listen window "DOMContentLoaded" restore-motion))
