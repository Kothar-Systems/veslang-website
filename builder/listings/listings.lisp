;;;; Listings of code with their title, their marks and what the build says.

(defpackage #:ves-website/builder/listings/listings
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace #:scan)
  (:import-from #:ves-website/builder/code/highlight
                #:highlight #:make-code-box #:make-fold-switch)
  (:import-from #:ves-website/builder/code/tool-output #:make-tool-lines)
  (:import-from #:ves-website/builder/common/json #:field)
  (:import-from #:ves-website/builder/common/texts #:join-texts #:read-numbers #:split-at-first)
  (:import-from #:ves-website/builder/html/html #:element #:escape-quoted #:mark-code)
  (:import-from #:ves-website/builder/listings/error-codes #:explain-error)
  (:import-from #:ves-website/builder/version #:name-version)
  (:export #:make-listing #:read-option))

(in-package #:ves-website/builder/listings/listings)

(defparameter *build-notes*
  '(("c" "GCC 14.2 gives no warning, even with" "-Wall" "-Wextra" "-Wconversion"
     "-Wstrict-overflow=5" "-fanalyzer")
    ("cpp" "G++ 14.2 gives no warning, even with" "-Wall" "-Wextra" "-Wconversion"
     "-Wstrict-overflow=5")
    ("asm" "An assembler never looks at values.")))

(defun read-option (name options)
  (cdr (assoc name options :test #'string=)))

(defun list-names (codes)
  "Codes with a space between them and the word and before the last."
  (let ((marked (mapcar (lambda (code) (element "code" nil code)) codes)))
    (format nil "~{~a~^ ~} and ~a" (butlast marked) (first (last marked)))))

(defun describe-build (language)
  (destructuring-bind (sentence &rest options)
      (rest (assoc language *build-notes* :test #'string=))
    (format nil "<b>It builds.</b> ~a~:[~; ~a.~]"
            sentence
            options
            (and options (list-names options)))))

(defun make-note (&rest contents)
  (element "p" '(:class "yet") contents))

(defun name-look (language options)
  (format nil "~:[code~;code output~]~:[~; stopped~]"
          (string= language "out")
          (read-option "stop" options)))

(defun read-stop-line (stop)
  (parse-integer (nth-value 1 (split-at-first ":" stop))))

(defun list-marked-lines (options)
  (let ((stop (read-option "stop" options)))
    (append (and stop (list (read-stop-line stop)))
            (read-numbers (read-option "mark" options)))))

(defun make-stop-note (stop verdict path-to-root)
  "STOP holds an error code and a line, such as V0501:3."
  (multiple-value-bind (code line) (split-at-first ":" stop)
    (let ((link (element "a" (list :href (uiop:strcat path-to-root "guide/errors.html#" code))
                         code))
          (message (field verdict "says")))
      (if message
          (element "div" '(:class "said")
                   (format nil "<b>The build stops on line ~a~:[~; of this listing~].</b>"
                           line
                           (field verdict "needs"))
                   (regex-replace code (make-tool-lines message) (list link)))
          (element "p" '(:class "stop")
                   (format nil "The build stops on line ~a with ~a, ~a."
                           line
                           link
                           (mark-code (explain-error code))))))))

(defun make-build-note (options verdict path-to-root)
  (let ((said (read-option "said" options))
        (stop (read-option "stop" options)))
    (cond (said (element "div" '(:class "said") (describe-build said)))
          (stop (make-stop-note stop verdict path-to-root)))))

(defun make-computer-note (source title)
  (when (and (scan "\\bLinux::|\\bStd(?:in|out)\\b" source)
             (equal title "src/main.ves"))
    (make-note "This is a program for your computer. Make its project with "
               "<code>ves new</code> and a name, and no board.")))

(defun make-proof-note (level)
  (when level
    (make-note (format nil "Write <code>proof = ~a</code> in <code>build.ves</code> " level)
               "for this one.")))

(defun make-needs-note (names)
  (when names
    (let* ((codes (mapcar (lambda (name) (element "code" nil (escape-quoted name))) names))
           (first-codes (join-texts ", " (butlast codes))))
      (make-note (format nil "This goes on from the listing~p of ~a~:[~; and ~]~a above."
                         (length codes)
                         first-codes
                         (rest codes)
                         (first (last codes)))))))

(defun make-version-note (verdict)
  (when (equal (field verdict "verdict") "not yet")
    (make-note (name-version) " doesn't build this one yet.")))

(defun make-listing (language source options verdict &optional (path-to-root ""))
  "The options may hold title, mark, stop, said and level."
  (let* ((title (read-option "title" options))
         (body (highlight source language (list-marked-lines options))))
    (element "figure" (list :class (name-look language options))
             (and title (element "figcaption" nil (escape-quoted title)))
             (make-code-box body)
             (make-fold-switch body)
             (make-build-note options verdict path-to-root)
             (make-computer-note source title)
             (make-proof-note (read-option "level" options))
             (and (null title) (make-needs-note (field verdict "needs")))
             (make-version-note verdict))))
