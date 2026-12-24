;;;; The class of a word of Ves, by the word and the line around it.

(defpackage #:ves-website/builder/code/ves-words
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:scan)
  (:import-from #:ves-website/builder/code/ves-tokens
                #:*built-in-types* #:*claim-values* #:*claims* #:*clause-words* #:*keywords*
                #:*layout-words* #:is-one-of)
  (:import-from #:ves-website/builder/common/texts #:holds)
  (:export #:find-word-class #:line-text #:make-line #:make-word #:word-text))

(in-package #:ves-website/builder/code/ves-words)

(defstruct line
  text has-claims has-layout)

;; The tokens before and after a word are empty at the ends of its line.
(defstruct word
  text before after is-first line)

(defun find-in-line (pattern word)
  (and (scan pattern (line-text (word-line word))) t))

(defun is-claim (word)
  (and (line-has-claims (word-line word))
       (or (is-one-of *claim-values* (word-text word))
           (and (word-is-first word) (is-one-of *claims* (word-text word))))))

(defun is-layout-word (word)
  (and (line-has-layout (word-line word))
       (is-one-of *layout-words* (word-text word))
       (not (word-is-first word))))

(defun is-not-member (word)
  (string/= (word-before word) "."))

(defun is-reserved (word)
  (and (is-one-of *keywords* (word-text word))
       (is-not-member word)
       (not (is-one-of '("(" "::") (word-after word)))))

(defun is-before-address (word)
  (find-in-line "\\bat 0x" word))

(defun is-declaration-head (word)
  (and (word-is-first word)
       (find-in-line "^\\s*\\w+ \\^?[A-Za-z_]" word)))

(defun is-in-wait (word)
  (holds "wait " (line-text (word-line word))))

(defun is-uncalled (word)
  (string/= (word-after word) "("))

(defun is-in-event (word)
  (find-in-line "^\\s*on (?:start|dma)" word))

(defun is-in-journal (word)
  (find-in-line "\\bjournal in\\b|\\bmigrate from\\b" word))

(defun is-before-origin (word)
  "Whether from says where a journal migrates from or where a checksum begins."
  (or (is-in-journal word)
      (find-in-line "\\bchecksum \\w+ from\\b" word)))

(defun is-in-extern (word)
  (holds "extern" (line-text (word-line word))))

;; These words are keywords only in some places.
(defparameter *keyword-places*
  '(("on" . is-not-member) ("when" . is-not-member) ("for" . is-not-member)
    ("at" . is-before-address) ("frame" . is-declaration-head) ("unit" . is-declaration-head)
    ("within" . is-in-wait) ("reduce" . is-uncalled) ("start" . is-in-event)
    ("half" . is-in-event) ("full" . is-in-event) ("version" . is-in-journal)
    ("migrate" . is-in-journal) ("from" . is-before-origin) ("c" . is-in-extern)))

(defun is-keyword (word)
  (let ((is-in-place (cdr (assoc (word-text word) *keyword-places* :test #'string=))))
    (or (is-one-of *clause-words* (word-text word))
        (is-reserved word)
        (and is-in-place (funcall is-in-place word)))))

(defun is-plain (word)
  ;; Name and code are types only in the signature of a function that makes code.
  (if (is-one-of '("name" "code") (word-text word))
      (not (find-in-line "\\(.*: name\\b.*= code \\{" word))
      (is-one-of '("frame" "unit" "within") (word-text word))))

(defun is-type (word)
  (let ((name (string-left-trim "^" (word-text word))))
    (or (is-one-of *built-in-types* name)
        (upper-case-p (char name 0)))))

(defun is-call (word)
  (string= (word-after word) "("))

;; The first rule that fits a word decides its class.
(defparameter *word-rules*
  '((is-claim . "claim") (is-layout-word . "lay") (is-keyword . "kw") (is-plain . nil)
    (is-type . "type") (is-call . "fn")))

(defun find-word-class (word)
  (cdr (assoc-if (lambda (has-class) (funcall has-class word)) *word-rules*)))
