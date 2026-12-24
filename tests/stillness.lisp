;;;; Tests that nothing on a page jumps while it loads or while a reader scrolls.

(defpackage #:ves-website/tests/stillness
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser/browser-forms #:do-each)
  (:import-from #:ves-website/builder/common/json #:field #:make-object)
  (:import-from #:ves-website/tests/browser/devtools #:send-command #:take-event)
  (:import-from #:ves-website/tests/browser/page
                #:*desktop* #:*phone* #:add-script #:ask #:close-page #:open-tab #:page-browser
                #:page-session #:rest-in-page #:send-to-page #:site-address #:site-browser
                #:size-width #:visit)
  (:import-from #:ves-website/tests/faults #:expect)
  (:export #:*tests*))

(in-package #:ves-website/tests/stillness)

(defparameter *pages*
  '("index.html" "why.html" "benchmarks.html" "guide/dma.html" "guide/proofs.html"))

;; A score of layout shift that a reader can't see.
(defparameter *largest-shift* 0.01)
(defparameter *seconds-without-fonts* 1)
(defparameter *stops* '(0.25 0.5 0.75 1))

(defparameter *record-shifts*
  '((setf (@ window shift-score) 0)

    (defun add-shifts (entries)
      (do-each (entry (chain entries (get-entries)))
        (incf (@ window shift-score) (@ entry value))))

    (chain (new (*performance-observer add-shifts))
           (observe (create type "layout-shift" buffered t)))))

(defun read-score (page)
  (ask page '(@ window shift-score)))

(defun wait-for-fonts (page)
  (ask page '(chain document fonts ready (then (lambda () t)))))

(defun start-visit (site size)
  "A visitor whose browser has the fonts from an earlier page."
  (let* ((browser (site-browser site))
         (visit (field (send-command browser "Target.createBrowserContext" (make-object))
                       "browserContextId"))
         (page (open-tab browser :size size :context visit)))
    (visit page (uiop:strcat (site-address site) "index.html"))
    (wait-for-fonts page)
    (close-page page)

    visit))

(defun measure-shifts (site visit size name)
  (let ((page (open-tab (site-browser site) :size size :context visit)))
    (add-script page *record-shifts*)
    (visit page (uiop:strcat (site-address site) name))

    (dolist (share *stops*)
      (ask page `(scroll-to 0 (* ,share (@ document document-element scroll-height))))
      (rest-in-page page 0.25))

    (prog1 (read-score page)
      (close-page page))))

(defun check-size (site size)
  (loop with visit = (start-visit site size)
        for name in *pages*
        for score = (measure-shifts site visit size name)
        append (expect (<= score *largest-shift*)
                       "~a at ~d shifts by ~,3f" name (size-width size) score)))

(defun check-scrolling (site)
  (append (check-size site *phone*)
          (check-size site *desktop*)))

(defun hold-fonts (page)
  "The page asks for its fonts and gets no answer."
  (send-to-page page "Fetch.enable"
                "patterns" (vector (make-object "urlPattern" "*.woff2*"))))

(defun release-fonts (page)
  (loop for facts = (take-event (page-browser page) "Fetch.requestPaused" (page-session page))
        while facts
        do (send-to-page page "Fetch.continueRequest" "requestId" (field facts "requestId"))))

(defun measure-late-fonts (site size name)
  (let ((page (open-tab (site-browser site) :size size)))
    (hold-fonts page)
    (add-script page *record-shifts*)
    (send-to-page page "Page.navigate" "url" (uiop:strcat (site-address site) name))
    (rest-in-page page *seconds-without-fonts*)
    (release-fonts page)
    (rest-in-page page 0.25)
    (release-fonts page)
    (wait-for-fonts page)
    (rest-in-page page 0.25)

    (prog1 (read-score page)
      (close-page page))))

(defun check-late-size (site size)
  (loop for name in *pages*
        for score = (measure-late-fonts site size name)
        append (expect (<= score *largest-shift*)
                       "~a at ~d shifts by ~,3f" name (size-width size) score)))

(defun check-late-fonts (site)
  (append (check-late-size site *phone*)
          (check-late-size site *desktop*)))

(defparameter *tests*
  '(("nothing jumps while a page loads and scrolls" . check-scrolling)
    ("no text jumps when the fonts come late" . check-late-fonts)))
