;;;; Runs the large numbers beside the scenes.

(var largest-count 2147483647)
(var seconds-of-a-count 3)
(var visible-readings (new (*weak-set)))

(defun slow-down (share)
  (- 1 (expt (- 1 (min 1 share)) 2.5)))

(defun write-count (place count last-count)
  "Zeros in front keep a number as wide as its last value, so nothing beside it moves."
  (let* ((width (length (*string last-count)))
         (digits (chain (*string count) (pad-start width "0")))
         (text (chain digits (replace (regex "/\\B(?=(\\d{3})+$)/g") ",")))
         (zeros (chain document (create-element "i"))))
    (setf (@ zeros text-content)
          (if count
              (aref (chain text (match (regex "/^[0,]*/"))) 0)
              text))

    (chain place (replace-children zeros
                                   (chain text (slice (length (@ zeros text-content))))))))

(defun write-two-digits (number)
  (chain (*string number) (pad-start 2 "0")))

(defun write-time (place seconds)
  (setf (@ place text-content)
        (+ (write-two-digits (floor (/ seconds 60)))
           ":"
           (write-two-digits (rem seconds 60)))))

(defun count-up-to (last-count)
  (lambda (place seconds)
    (let ((count (round (* (slow-down (/ seconds seconds-of-a-count)) last-count))))
      (write-count place count last-count)

      (< seconds seconds-of-a-count))))

(defun run-ticks (place seconds)
  (let* ((moment (rem seconds 9))
         (is-over (> moment 6))
         (count (min largest-count (floor (* (expt (/ moment 5.6) 2.2) largest-count)))))
    (write-count place (if is-over (1+ largest-count) count) largest-count)
    (toggle-class (@ place parent-element) "wrong" is-over)

    t))

(defun run-thrust (place seconds)
  (write-time place (round (* (slow-down (/ seconds 4)) 660)))

  (< seconds 4))

;; Each takes its place and the seconds since it began, and says whether it goes on.
(var runs (create ticks run-ticks
                  thrust run-thrust
                  cycles (count-up-to 933000)
                  cars (count-up-to 134951)))

(defun run-reading (place)
  (let ((run (getprop runs (@ place dataset reading)))
        (start (chain performance (now))))
    (defun paint-step ()
      (let ((goes-on (run place (/ (- (chain performance (now)) start) 1000))))
        (when (and goes-on
                   (chain visible-readings (has place))
                   (not (is-motion-halted)))
          (request-animation-frame paint-step))))

    (paint-step)))

(defun show-reading (place)
  (chain visible-readings (add place))

  (unless (or (is-motion-reduced) (is-motion-halted))
    (run-reading place)))

(defun note-reading (entry)
  (if (@ entry is-intersecting)
      (show-reading (@ entry target))
      (chain visible-readings (delete (@ entry target)))))

(var watcher (make-watcher note-reading threshold 0.6))

(do-each (place (select-all "[data-reading]"))
  (chain watcher (observe place)))
