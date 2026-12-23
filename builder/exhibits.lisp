;;;; The programs that the front page takes apart.

(defpackage #:ves-website/builder/exhibits
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/cases
                #:find-tool-result #:list-case-programs #:make-case-listing)
  (:import-from #:ves-website/builder/highlight #:highlight #:make-code-box)
  (:import-from #:ves-website/builder/html #:element)
  (:import-from #:ves-website/builder/json #:field #:list-pairs)
  (:import-from #:ves-website/builder/numbers #:format-count)
  (:import-from #:ves-website/builder/programs #:read-program)
  (:import-from #:ves-website/builder/tabs #:make-tab)
  (:import-from #:ves-website/builder/texts #:join-lines #:split-at-first)
  (:import-from #:ves-website/builder/tool-output #:make-tool-lines)
  (:export #:count-code-bytes #:make-exhibit #:read-report #:show-machine-code #:show-mistake
           #:show-program))

(in-package #:ves-website/builder/exhibits)

(defun is-fix (kind)
  (string= kind "fix"))

(defun make-pane (case-name kind program)
  (element "div" '(:class "pane")
           (make-case-listing case-name
                              (if (is-fix kind) "fix" "stop")
                              program
                              (find-tool-result case-name kind))))

(defun make-exhibit (case-name)
  "One program and the ways to break it, each on a tab with what the build says."
  (let ((programs (list-pairs (list-case-programs case-name))))
    (element "div" '(:class "tabs many" :role "group" :aria-label "The program")
             (loop for (kind . program) in programs
                   collect (make-tab case-name kind (field program "tab") :is-open (is-fix kind)))
             (loop for (kind . program) in programs
                   collect (make-pane case-name kind program)))))

(defun show-program (case-name words)
  "The words are the kind of a program and, if they say so, the lines to show."
  (multiple-value-bind (kind spans) (split-at-first " " words)
    (let ((source (read-program (format nil "cases/~a/~a.ves" case-name kind)
                                (and (string/= spans "") spans))))
      (element "figure" '(:class "code") (make-code-box (highlight source "ves"))))))

(defun show-mistake (case-name kind)
  (make-tool-lines (list (first (field (find-tool-result case-name kind) "says")))))

(defun show-machine-code (case-name kind)
  (let ((instructions (field (find-tool-result case-name kind) "machine")))
    (element "pre" '(:class "machine")
             (element "code" nil (highlight (join-lines instructions) "asm")))))

(defun count-code-bytes (case-name kind)
  (format-count (field (find-tool-result case-name kind) "bytes")))

(defun read-report (case-name fact)
  "A number that the build worked out for a program, such as its stack in bytes."
  (format-count (field (field (find-tool-result case-name "fix") "report") fact)))
