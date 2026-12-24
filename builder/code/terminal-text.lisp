;;;; The colors of terminal text.

(defpackage #:ves-website/builder/code/terminal-text
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:scan)
  (:import-from #:ves-website/builder/code/spans #:make-span)
  (:import-from #:ves-website/builder/common/matches #:find-matches #:found-groups)
  (:import-from #:ves-website/builder/common/texts #:cut-start #:join-texts #:starts-with)
  (:import-from #:ves-website/builder/html/html #:escape-text)
  (:export #:render-command #:render-output))

(in-package #:ves-website/builder/code/terminal-text)

(defparameter *message-classes* '(("error" . "err") ("warning" . "warn")))
(defparameter *help* "help:")

(defun render-argument (word)
  (make-span (if (starts-with "--" word) "num" "arg") word))

(defun render-command (line)
  (destructuring-bind (program &optional command &rest arguments)
      (uiop:split-string line :separator " ")
    (if (and command (string= program "ves"))
        (join-texts " " (list* (make-span "fn" program)
                               (make-span "kw" command)
                               (mapcar #'render-argument arguments)))
        (escape-text line))))

(defun render-message (kind code text)
  (list (make-span (cdr (assoc kind *message-classes* :test #'string=))
                   (uiop:strcat kind code))
        (escape-text (or text ""))))

(defun render-output (line)
  (let ((message (first (find-matches "^(error|warning)(\\[V\\d+\\])(:.*)?$" line))))
    (cond (message (apply #'render-message (found-groups message)))
          ((scan "^\\s*\\^+\\s*$" line) (make-span "err" line))
          ((starts-with *help* line)
           (list (make-span "help" *help*)
                 (escape-text (cut-start *help* line))))
          (t (escape-text line)))))
