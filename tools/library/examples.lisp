;;;; Makes a small program from the lines of code that stand in the text of a module.

(defpackage #:ves-website/tools/library/examples
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all #:scan)
  (:export #:make-program))

(in-package #:ves-website/tools/library/examples)

(defun indent (code width)
  "Moves each line that holds something to the right."
  (regex-replace-all "(?m)^(?=.)" code (make-string width :initial-element #\Space)))

(defun make-use-line (module-name code)
  "Code that calls a module such as Text::NumberText by its last name needs a line that names it."
  (let* ((colons (search "::" module-name :from-end t))
         (last-name (and colons (subseq module-name (+ colons 2)))))
    (if (and last-name (scan (format nil "(?<!:)\\b~a::" last-name) code))
        (format nil "use ~a~%~%" module-name)
        "")))

(defun make-reactor (code)
  "Lines from the first owns on are members of a reactor, and what stands above them stays above it.
Other lines run at its start."
  (let ((members-start (scan "(?m)^owns " code)))
    (if members-start
        (format nil "~areactor Main {~%~a}~%"
                (subseq code 0 members-start)
                (indent (subseq code members-start) 4))
        (format nil "reactor Main {~%    on start {~%~a    }~%}~%" (indent code 8)))))

(defun make-program (module-name code)
  (uiop:strcat (make-use-line module-name code) (make-reactor code)))
