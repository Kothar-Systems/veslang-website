;;;; Switches the boards of the cluster and shows who takes over, from recorded runs.

(var switched-at 3000)
(var work (list "drives the motor" "runs the camera" "draws the map"))

(var lone-board
     (+ "The motor stops. Only one board is left, and it can't know whether another one still "
        "drives it."))

(var cluster (select ".cluster"))
(var records (chain *json* (parse (@ (select "script" cluster) text-content))))
(var boards (select-all ".board" cluster))
(var news (select ".news" cluster))

;; Sets of boards are numbers with one bit for each board.
(var state (create running 7 holders (list 1 2 4) timers (list)))

(defun has-board (set place)
  (/= (logand set (expt 2 place)) 0))

(defun read-load (item)
  (*number (chain item style (get-property-value "--load"))))

(defun add-loads (items)
  (chain items
         (filter (lambda (item) (has-class item "on")))
         (reduce (lambda (sum item) (+ sum (read-load item))) 0)))

(defun describe-load (place items)
  (if (has-board (@ state running) place)
      (+ "busy " (add-loads items) " % of the time")
      "no power"))

(defun show-duty (duty holders)
  (setf (getprop state 'holders duty) holders)

  (do-each ((board place) boards)
    (let ((items (select-all "li" board)))
      (toggle-class (aref items duty) "on" (has-board holders place))
      (setf (@ (select ".load" board) text-content) (describe-load place items)))))

(defun make-moment (milliseconds)
  (let ((moment (chain document (create-element "b"))))
    (setf (@ moment text-content) (+ "after " milliseconds " ms"))

    moment))

(defun add-news (text milliseconds)
  (let ((line (chain document (create-element "li"))))
    (when milliseconds
      (chain line (append (make-moment milliseconds) " ")))

    (chain line (append text))
    (chain news (append line))))

(defun is-alone ()
  (= (length (chain boards (filter (lambda (board place)
                                     (has-board (@ state running) place)))))
     1))

(defun tell-change (duty holders milliseconds before)
  "A duty has one holder when the set is a power of two."
  (let* ((place (chain *math (log2 holders)))
         (is-taken (and (chain *number (is-integer place))
                        (/= holders (aref before duty))))
         (is-motor-lost (and (= duty 0) (= holders 0) (is-alone))))
    (cond (is-taken (add-news (+ "Board " place " " (aref work duty) " now.") milliseconds))
          (is-motor-lost (add-news lone-board milliseconds)))))

(defun plan-change (duty holders milliseconds before)
  (defun make-change ()
    (show-duty duty holders)

    (when (@ state running)
      (tell-change duty holders milliseconds before)))

  (chain state timers (push (set-timeout make-change milliseconds))))

(defun play-record (record)
  (let ((before (chain state holders (slice))))
    (do-each (change (@ record changes))
      (destructuring-bind (time duty holders) change
        (cond ((< time switched-at)
               (show-duty duty holders)
               (setf (aref before duty) holders))

              (t
               (plan-change duty holders (- time switched-at) before)))))))

(defun show-power (place)
  (let* ((is-on (has-board (@ state running) place))
         (board (aref boards place))
         (action (if is-on "off" "on"))
         (event (if is-on " has power again." " lost its power.")))
    (toggle-class board "dark" (not is-on))
    (setf (@ (select "button" board) text-content) (+ "Switch board " place " " action)
          (@ news text-content) "")

    (add-news (+ "Board " place event))

    (unless (@ state running)
      (add-news "Every board is off, so nothing runs."))))

(defun find-record (place)
  (chain records (find (lambda (record)
                         (and (= (@ record before) (@ state running))
                              (= (@ record board) place))))))

(defun switch-board (place)
  (let ((record (find-record place)))
    (do-each (timer (@ state timers))
      (clear-timeout timer))

    (setf (@ state timers) (list)
          (@ state running) (logxor (@ state running) (expt 2 place)))

    (show-power place)
    (play-record record)))

(do-each ((board place) boards)
  (let ((button (select "button" board)))
    (setf (@ button hidden) false)

    (listen button "click" (lambda () (switch-board place)))))
