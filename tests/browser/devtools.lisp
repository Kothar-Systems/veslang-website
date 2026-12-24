;;;; Starts Chromium and speaks its DevTools protocol, JSON messages that end with a zero letter.

(defpackage #:ves-website/tests/browser/devtools
  (:use #:common-lisp)
  (:import-from #:com.inuoe.jzon #:stringify)
  (:import-from #:ves-website/builder/common/json #:field #:make-object #:parse-json)
  (:import-from #:ves-website/tools/running/commands #:make-work-folder)
  (:export #:send-command #:start-browser #:stop-browser #:take-event #:wait-for-event
           #:wait-seconds))

(in-package #:ves-website/tests/browser/devtools)

;; EVENTS holds the messages that nobody has asked for yet, the oldest first.
(defstruct browser
  process profile (last-number 0) (events '()))

;; Draws WebGL without a graphics chip, as a build server has none.
(defparameter *flags*
  '("--headless" "--remote-debugging-pipe" "--no-first-run" "--no-default-browser-check"
    "--hide-scrollbars" "--mute-audio" "--use-angle=swiftshader" "--enable-unsafe-swiftshader"
    "--disable-background-timer-throttling" "--disable-renderer-backgrounding"
    "--disable-backgrounding-occluded-windows" "--disable-dev-shm-usage"))

;; Chromium reads commands from its file 3 and writes answers to its file 4.
(defparameter *join-files* "exec \"$@\" 3<&0 4>&1 >&2")

(defparameter *seconds-to-answer* 60)
(defparameter *seconds-between-looks* 0.002)

(defun find-program ()
  "CHROMIUM of the shell names the browser."
  (or (uiop:getenv "CHROMIUM") "google-chrome"))

(defun start-browser ()
  (let* ((profile (make-work-folder))
         (words (list* "sh" "-c" *join-files* "sh"
                       (find-program)
                       (format nil "--user-data-dir=~a" (namestring profile))
                       *flags*)))
    (make-browser :profile profile
                  :process (uiop:launch-program words
                                                :input :stream
                                                :output :stream
                                                :error-output nil
                                                :external-format :utf-8))))

(defun find-output (browser)
  (uiop:process-info-output (browser-process browser)))

(defun read-to-zero (stream)
  (with-output-to-string (text)
    (loop for letter = (read-char stream)
          until (char= letter (code-char 0))
          do (write-char letter text))))

(defun read-message (browser seconds)
  "NIL when none comes in time."
  (loop with output = (find-output browser)
        with end = (+ (get-internal-real-time) (* seconds internal-time-units-per-second))
        when (listen output)
          return (parse-json (read-to-zero output))
        when (> (get-internal-real-time) end)
          return nil
        do (sleep *seconds-between-looks*)))

(defun keep-event (browser message)
  (setf (browser-events browser)
        (append (browser-events browser) (list message))))

(defun write-message (browser message)
  (let ((input (uiop:process-info-input (browser-process browser))))
    (write-string (stringify message) input)
    (write-char (code-char 0) input)
    (finish-output input)))

(defun read-result (message method)
  (let ((fault (field message "error")))
    (when fault
      (error "~a: ~a" method (field fault "message")))

    (field message "result")))

(defun send-command (browser method parameters &optional session)
  "Gives the result once the browser has answered. SESSION names the page that the command is for."
  (let* ((number (incf (browser-last-number browser)))
         (message (make-object "id" number "method" method "params" parameters)))
    (when session
      (setf (gethash "sessionId" message) session))

    (write-message browser message)

    (loop for answer = (or (read-message browser *seconds-to-answer*)
                           (error "no answer to ~a" method))
          when (eql (field answer "id") number)
            return (read-result answer method)
          do (keep-event browser answer))))

(defun is-event (message method session)
  (and (equal (field message "method") method)
       (equal (field message "sessionId") session)))

(defun take-event (browser method session)
  "The facts of the oldest event of this kind that has come, or NIL."
  (let ((event (find-if (lambda (message) (is-event message method session))
                        (browser-events browser))))
    (when event
      (setf (browser-events browser) (remove event (browser-events browser) :test #'eq))

      (field event "params"))))

(defun wait-for-event (browser method session)
  (loop for facts = (take-event browser method session)
        when facts
          return facts
        do (keep-event browser (or (read-message browser *seconds-to-answer*)
                                   (error "~a never came" method)))))

(defun wait-seconds (browser seconds)
  "Keeps the events that come in the meantime."
  (loop with end = (+ (get-internal-real-time) (* seconds internal-time-units-per-second))
        for rest = (/ (- end (get-internal-real-time)) internal-time-units-per-second)
        while (plusp rest)
        do (let ((message (read-message browser rest)))
             (when message
               (keep-event browser message)))))

(defun delete-profile (folder)
  "The helpers of the browser may write into the folder for a moment longer than it runs."
  (loop repeat 20
        do (handler-case
               (progn
                 (uiop:delete-directory-tree folder :validate t :if-does-not-exist :ignore)
                 (return))
             (file-error ()
               (sleep 0.1)))))

(defun stop-browser (browser)
  "Asks it to close, and ends it when it no longer listens."
  (handler-case (send-command browser "Browser.close" (make-object))
    (error ()
      (uiop:terminate-process (browser-process browser) :urgent t)))

  (uiop:wait-process (browser-process browser))
  (delete-profile (browser-profile browser)))
