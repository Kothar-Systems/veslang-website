;;;; Opens pages of the site in a browser, and does what a reader does there.

(defpackage #:ves-website/tests/browser/page
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser/browser-forms #:select)
  (:import-from #:ves-website/builder/common/json #:field #:make-object)
  (:import-from #:ves-website/tests/browser/devtools
                #:send-command #:take-event #:wait-for-event #:wait-seconds)
  (:import-from #:ves-website/tests/browser/page-tools #:*page-tools*)
  (:export #:*desktop* #:*phone* #:add-script #:ask #:check-pages #:click #:close-page
           #:fill-in #:make-site #:open-page #:open-tab #:page-browser #:page-session #:press-key
           #:rest-in-page #:run-forms #:scroll-to #:send-to-page #:site-address #:site-browser
           #:size-width #:visit #:wait-until))

(in-package #:ves-website/tests/browser/page)

(defstruct site
  browser address)

(defstruct page
  browser target session)

(defstruct size
  width height)

(defparameter *desktop* (make-size :width 1350 :height 800))
(defparameter *phone* (make-size :width 390 :height 844))

;; The name of a key, its number on Windows and the text that it types.
(defparameter *keys*
  '(("/" 191 "/") ("Enter" 13 #.(string #\Return)) ("Escape" 27 nil)))

(defparameter *seconds-to-wait* 30)
(defparameter *seconds-between-looks* 0.02)
(defparameter *seconds-at-rest* 0.1)

(defun send-to-page (page method &rest names-and-values)
  (send-command (page-browser page)
                method
                (apply #'make-object names-and-values)
                (page-session page)))

;; Parenscript keeps tables that only one thread may use at a time.
(defparameter *compiler-lock* (sb-thread:make-mutex :name "Parenscript"))

(defun compile-forms (forms)
  "One function around the forms, which gives the value of the last one."
  (sb-thread:with-mutex (*compiler-lock*)
    (ps* `((lambda () ,@forms)))))

(defun read-answer (answer)
  (let ((fault (field answer "exceptionDetails")))
    (when fault
      (error "the page says ~a"
             (field (field fault "exception" (make-object)) "description" (field fault "text"))))

    (field (field answer "result") "value")))

(defun run-forms (page forms)
  "Runs Parenscript in the page, and waits when it gives a promise. Arrays come back as lists."
  (read-answer (send-to-page page "Runtime.evaluate"
                             "expression" (compile-forms forms)
                             "awaitPromise" t
                             "returnByValue" t)))

(defun ask (page form)
  (run-forms page (list form)))

(defun rest-in-page (page seconds)
  (wait-seconds (page-browser page) seconds))

(defun wait-until (page form)
  "Asks again and again until the form gives something true."
  (loop repeat (ceiling *seconds-to-wait* *seconds-between-looks*)
        when (ask page form)
          return t
        do (rest-in-page page *seconds-between-looks*)
        finally (error "it never came true: ~(~s~)" form)))

(defun add-script (page forms)
  "The forms run in each document of the page before its own scripts."
  (send-to-page page "Page.addScriptToEvaluateOnNewDocument" "source" (compile-forms forms)))

(defun set-size (page size)
  (send-to-page page "Emulation.setDeviceMetricsOverride"
                "width" (size-width size)
                "height" (size-height size)
                "deviceScaleFactor" 1
                "mobile" nil))

(defun ask-for-less-motion (page)
  (send-to-page page "Emulation.setEmulatedMedia"
                "features" (vector (make-object "name" "prefers-reduced-motion"
                                                "value" "reduce"))))

(defun attach-to-target (browser target)
  (let ((answer (send-command browser "Target.attachToTarget"
                              (make-object "targetId" target "flatten" t))))
    (make-page :browser browser :target target :session (field answer "sessionId"))))

(defun open-tab (browser &key (size *desktop*) is-still context)
  "An empty page. IS-STILL is for a reader who asks for less motion. CONTEXT names a visit."
  (let* ((facts (make-object "url" "about:blank"))
         (target (progn
                   (when context
                     (setf (gethash "browserContextId" facts) context))

                   (field (send-command browser "Target.createTarget" facts) "targetId")))
         (page (attach-to-target browser target)))
    (send-to-page page "Page.enable")
    (send-to-page page "Runtime.enable")
    (send-to-page page "Emulation.setFocusEmulationEnabled" "enabled" t)
    (set-size page size)

    (when is-still
      (ask-for-less-motion page))

    page))

(defun visit (page address)
  "Comes back once the page and all its files have loaded."
  (loop while (take-event (page-browser page) "Page.loadEventFired" (page-session page)))

  (send-to-page page "Page.navigate" "url" address)
  (wait-for-event (page-browser page) "Page.loadEventFired" (page-session page)))

(defun open-page (site name &key (size *desktop*) is-still)
  (let ((page (open-tab (site-browser site) :size size :is-still is-still)))
    (add-script page *page-tools*)
    (visit page (uiop:strcat (site-address site) name))

    page))

(defun close-page (page)
  (send-command (page-browser page) "Target.closeTarget"
                (make-object "targetId" (page-target page))))

(defun find-middle (page selector)
  "The middle of an element once it is in view."
  (run-forms page
             `((let ((element (select ,selector)))
                 (chain element (scroll-into-view (create block "center" behavior "instant")))

                 (let ((box (chain element (get-bounding-client-rect))))
                   (list (/ (+ (@ box left) (@ box right)) 2)
                         (/ (+ (@ box top) (@ box bottom)) 2)))))))

(defun find-resting-middle (page selector)
  "Pictures that load late can still move an element that is in view."
  (loop repeat (ceiling *seconds-to-wait* *seconds-at-rest*)
        for earlier-middle = nil then middle
        for middle = (find-middle page selector)
        when (equal middle earlier-middle)
          return middle
        do (rest-in-page page *seconds-at-rest*)
        finally (error "~a never stands still" selector)))

(defun move-mouse (page kind x y)
  (send-to-page page "Input.dispatchMouseEvent"
                "type" kind
                "x" x
                "y" y
                "button" "left"
                "clickCount" 1))

(defun wait-for-paint (page)
  "A browser drops every click that comes before a page has painted something."
  (wait-until page '(> (length (chain performance
                                      (get-entries-by-name "first-contentful-paint")))
                       0)))

(defun click (page selector)
  (wait-for-paint page)

  (destructuring-bind (x y) (find-resting-middle page selector)
    (dolist (kind '("mouseMoved" "mousePressed" "mouseReleased"))
      (move-mouse page kind x y))))

(defun press-key (page key)
  (destructuring-bind (number text) (rest (assoc key *keys* :test #'string=))
    (let ((facts (list "key" key "code" key "windowsVirtualKeyCode" number)))
      (apply #'send-to-page page "Input.dispatchKeyEvent" "type" "keyDown"
             (if text (list* "text" text facts) facts))
      (apply #'send-to-page page "Input.dispatchKeyEvent" "type" "keyUp" facts))))

(defun fill-in (page selector text)
  "Puts the text into a field or picks it from a list, and tells the page of it."
  (run-forms page
             `((let ((element (select ,selector)))
                 (setf (@ element value) ,text)

                 (chain element (dispatch-event (new (*event "input" (create bubbles t)))))
                 (chain element (dispatch-event (new (*event "change" (create bubbles t)))))))))

(defun scroll-to (page selector)
  (ask page `(scroll-to 0 (+ (@ (chain (select ,selector) (get-bounding-client-rect)) top)
                             scroll-y))))

(defun check-page (site name size forms)
  (let ((page (open-page site name :size size :is-still t)))
    (unwind-protect
         (loop for fault in (run-forms page forms)
               collect (format nil "~a at ~d: ~a" name (size-width size) fault))
      (close-page page))))

(defun check-pages (site names sizes forms)
  "The faults that the forms find on each page at each size of window."
  (loop for size in sizes
        append (loop for name in names
                     append (check-page site name size forms))))
