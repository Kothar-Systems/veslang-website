;;;; Curly quotes, and numbers and names that stay on one line, outside of code.

(defpackage #:ves-website/builder/html/typeset
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:create-scanner #:regex-replace-all #:scan-to-strings)
  (:import-from #:ves-website/builder/common/matches #:split-around)
  (:import-from #:ves-website/builder/common/texts
                #:ends-with #:join-texts #:replace-text #:split-words #:starts-with)
  (:export #:typeset))

(in-package #:ves-website/builder/html/typeset)

(defparameter *code* '("pre" "code" "script" "style" "svg"))
(defparameter *blocks* '("p" "li" "td" "th" "div" "dd" "dt" "h1" "h2" "h3"))
(defparameter *units* "%|ns|µs|ms|s|min|bytes|KB|MB|GB|Hz|MHz|km|rpm|cycles|instr\\.")
(defparameter *measure* (create-scanner (format nil "(\\d) (?=(?:~a)(?![\\w-]))" *units*)))
(defparameter *joined-measure* (format nil "\\1~c" (code-char 160)))

;; A browser may break a line behind any hyphen.
(defparameter *names-with-hyphens* (create-scanner "RISC-V"))
(defparameter *unbroken-name* "<span class=\"unbroken\">\\&</span>")

;; These hold text and no elements.
(defparameter *text-only* '("title" "option"))

(defun is-quote-open (letter-before)
  "NIL stands for the start of a block."
  (or (null letter-before)
      (find letter-before "([")
      (null (split-words (string letter-before)))))

(defun curl-quote (letter letter-before)
  (let ((is-open (is-quote-open letter-before)))
    (case letter
      (#\' (if is-open #\‘ #\’))
      (#\" (if is-open #\“ #\”))
      (t letter))))

(defun curl-quotes (text letter-before)
  (let ((plain-text (replace-text (replace-text text "&#x27;" "'") "&quot;" "\"")))
    (map 'string
         (lambda (letter)
           (setf letter-before (curl-quote letter letter-before)))
         plain-text)))

(defun join-measures (text)
  (regex-replace-all *measure* text *joined-measure*))

(defun join-names (text)
  (regex-replace-all *names-with-hyphens* text *unbroken-name*))

(defun read-tag-name (tag)
  (string-downcase (aref (nth-value 1 (scan-to-strings "^</?\\s*([a-zA-Z0-9]*)" tag)) 0)))

(defun is-one-of (names name)
  (member name names :test #'string=))

(defun update-open-code (open-code tag)
  "Gives the elements with code that are open behind a tag, the innermost first."
  (let ((name (read-tag-name tag)))
    (cond ((not (is-one-of *code* name)) open-code)
          ((starts-with "</" tag) (rest open-code))
          ((ends-with "/>" tag) open-code)
          (t (cons name open-code)))))

(defun find-letter-before (tag letter-before)
  "The letter that decides the way of a quote right behind the tag."
  (let ((name (read-tag-name tag)))
    (cond ((is-one-of *blocks* name) nil)
          ((and (is-one-of *code* name) (starts-with "</" tag)) #\x)
          (t letter-before))))

(defun typeset (page)
  (let ((open-code '())
        (letter-before nil)
        (last-tag-name nil))
    (flet ((typeset-piece (piece)
             (cond ((starts-with "<" piece)
                    (setf open-code (update-open-code open-code piece)
                          letter-before (find-letter-before piece letter-before)
                          last-tag-name (read-tag-name piece))
                    piece)

                   (open-code piece)

                   (t
                    (let ((text (join-measures (curl-quotes piece letter-before))))
                      (setf letter-before (char text (1- (length text))))

                      (if (is-one-of *text-only* last-tag-name)
                          text
                          (join-names text)))))))
      (join-texts "" (mapcar #'typeset-piece (split-around "<[^>]+>" page))))))
