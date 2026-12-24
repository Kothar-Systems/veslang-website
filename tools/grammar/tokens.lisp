;;;; Splits Ves code into the tokens that the grammar page names.

(defpackage #:ves-website/tools/grammar/tokens
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/code/tokens
                #:compile-tokens #:make-token #:split-tokens #:token-kind #:token-text)
  (:import-from #:ves-website/builder/common/matches #:find-matches #:found-groups #:found-start)
  (:import-from #:ves-website/builder/common/texts #:split-lines)
  (:export #:read-tokens))

(in-package #:ves-website/tools/grammar/tokens)

(defparameter *token-rules*
  (compile-tokens
   '(("doc_tag" "@\\w+\\s*\"\"\"[\\s\\S]*?\"\"\"")
     ("text" "\"(?:\\\\.|[^\"\\\\])*\"")
     ("quantity" "\\d[\\d_]*(?:\\.\\d+)?(?:KiB|MiB|ms|us|uJ|s)\\b")
     ("decimal" "\\d[\\d_]*\\.\\d+(?:e-?\\d+)?|\\d[\\d_]*e-?\\d+")
     ("integer" "0x[0-9A-Fa-f_]+|\\d[\\d_]*")
     ("TypeName" "[A-Z]\\w*")
     ("name" "[a-z]\\w*")
     ("NL" "\\n")
     ("sign" "::|->|\\.\\.|[+*-][%|]|<<|>>|[=!<>]=|[-+*/%&|^<>=.,:;?!$~()\\[\\]{}_]")
     (:space "[ \\t]+"))))

(defparameter *line-end* (make-token :kind "NL" :text (string #\Newline)))

(defun is-line-end (token)
  (equal (token-kind token) "NL"))

(defun check-all-read (tokens source)
  "Stops where the source holds something that is no token."
  (let ((read-length (reduce #'+ tokens :key (lambda (token) (length (token-text token))))))
    (unless (= read-length (length source))
      (error "~d letters of this code are no token: ~a"
             (- (length source) read-length)
             source))))

(defun split-type-ends (tokens)
  "Two signs > that end a type inside another one are no shift, which stands between spaces."
  (loop for token in tokens
        for before = nil then previous
        for previous = token
        if (and (string= (token-text token) ">>") before (not (eq (token-kind before) :space)))
          append (list (make-token :kind "sign" :text ">") (make-token :kind "sign" :text ">"))
        else
          collect token))

(defun match-tokens (source)
  (let ((tokens (split-tokens *token-rules* source)))
    (check-all-read tokens source)

    (remove :space (split-type-ends tokens) :key #'token-kind)))

(defun follow-brackets (open-brackets text)
  (cond ((member text '("(" "[" "{") :test #'string=) (cons text open-brackets))
        ((member text '(")" "]" "}") :test #'string=) (rest open-brackets))
        (t open-brackets)))

(defun is-idle-line-end (token open-brackets before)
  "A line end inside round or square brackets, or after another line end, is no token."
  (and (is-line-end token)
       (or (member (first open-brackets) '("(" "[") :test #'equal)
           (and before (is-line-end before)))))

(defun read-plain-tokens (source)
  (let ((tokens '())
        (open-brackets '()))
    (dolist (token (match-tokens source))
      (unless (is-idle-line-end token open-brackets (first tokens))
        (setf open-brackets (follow-brackets open-brackets (token-text token)))
        (push token tokens)))

    (when (and tokens (not (is-line-end (first tokens))))
      (push *line-end* tokens))

    (nreverse tokens)))

(defun read-assembly-lines (text)
  "Each line of assembly is one token."
  (loop for line in (split-lines text)
        for words = (string-trim " " line)
        unless (string= words "")
          append (list (make-token :kind "line" :text words) *line-end*)))

(defun read-tokens (source)
  (let ((block (first (find-matches
                       "(?s)(\\basm touches [^\\n{]*\\{\\n)(.*?)(\\n *\\}.*)$" source))))
    (if block
        (destructuring-bind (head lines foot) (found-groups block)
          (append (read-plain-tokens
                   (uiop:strcat (subseq source 0 (found-start block)) head))
                  (read-assembly-lines lines)
                  (read-plain-tokens (subseq foot 1))))
        (read-plain-tokens source))))
