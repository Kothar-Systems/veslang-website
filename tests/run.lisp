;;;; Tries the built site in Chromium. Words such as tabs or search pick some of the tests.

(defpackage #:ves-website/tests/run
  (:use #:common-lisp)
  (:import-from #:ves-website/tests/browser/devtools #:start-browser #:stop-browser)
  (:import-from #:ves-website/tests/browser/page #:make-site)
  (:import-from #:ves-website/tests/browser/site-server
                #:find-address #:start-server #:stop-server)
  (:import-from #:ves-website/tests/charts)
  (:import-from #:ves-website/tests/cluster)
  (:import-from #:ves-website/tests/links)
  (:import-from #:ves-website/tests/menu)
  (:import-from #:ves-website/tests/motion)
  (:import-from #:ves-website/tests/overlaps)
  (:import-from #:ves-website/tests/padding)
  (:import-from #:ves-website/tests/pairs)
  (:import-from #:ves-website/tests/parts)
  (:import-from #:ves-website/tests/pictures)
  (:import-from #:ves-website/tests/recovery)
  (:import-from #:ves-website/tests/results)
  (:import-from #:ves-website/tests/scenes)
  (:import-from #:ves-website/tests/scripts)
  (:import-from #:ves-website/tests/search)
  (:import-from #:ves-website/tests/sideways)
  (:import-from #:ves-website/tests/stars)
  (:import-from #:ves-website/tests/stillness)
  (:import-from #:ves-website/tests/tabs)
  (:import-from #:ves-website/tools/running/threads #:map-in-parallel)
  (:export #:main))

(in-package #:ves-website/tests/run)

(defparameter *files*
  '("charts" "cluster" "links" "menu" "motion" "overlaps" "padding" "pairs" "parts"
    "pictures" "recovery" "results" "scenes" "scripts" "search" "sideways" "stars" "stillness"
    "tabs"))

(defparameter *browsers-at-once* 3)

(defstruct verdict
  title faults seconds)

(defun list-tests (file)
  "Pairs of a title and the function that gives the faults."
  (let ((package (find-package (format nil "VES-WEBSITE/TESTS/~:@(~a~)" file))))
    (symbol-value (find-symbol "*TESTS*" package))))

(defun try-test (function address)
  "Each test gets a browser of its own. One that breaks off has its reason as a fault."
  (let ((browser (start-browser)))
    (unwind-protect
         (handler-case (funcall function (make-site :browser browser :address address))
           (error (reason)
             (list (princ-to-string reason))))
      (stop-browser browser))))

(defun run-test (test address)
  (let* ((start (get-internal-real-time))
         (faults (try-test (cdr test) address))
         (passed-time (- (get-internal-real-time) start)))
    (make-verdict :title (car test)
                  :faults faults
                  :seconds (/ passed-time internal-time-units-per-second))))

(defun print-verdict (verdict)
  (format t "~:[WRONG~;right~] ~5,1f s  ~a~%"
          (null (verdict-faults verdict))
          (verdict-seconds verdict)
          (verdict-title verdict))
  (format t "~{      ~a~%~}" (verdict-faults verdict)))

(defun main (words)
  (let* ((tests (mapcan (lambda (file) (copy-list (list-tests file))) (or words *files*)))
         (server (start-server))
         (address (find-address server))
         (verdicts (unwind-protect
                        (map-in-parallel *browsers-at-once*
                                         (lambda (test) (run-test test address))
                                         tests)
                     (stop-server server)))
         (wrong-count (count-if #'verdict-faults verdicts)))
    (mapc #'print-verdict verdicts)
    (format t "~d tests, ~d wrong~%" (length verdicts) wrong-count)

    (zerop wrong-count)))
