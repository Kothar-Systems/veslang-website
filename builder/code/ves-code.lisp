;;;; The colors of Ves code.

(defpackage #:ves-website/builder/code/ves-code
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:scan)
  (:import-from #:ves-website/builder/code/spans #:make-span)
  (:import-from #:ves-website/builder/code/tokens #:token-kind #:token-text)
  (:import-from #:ves-website/builder/code/ves-blocks
                #:find-blocks-after #:make-open-blocks #:open-blocks-claims #:open-blocks-doc
                #:open-blocks-layout)
  (:import-from #:ves-website/builder/code/ves-tokens #:is-one-of #:split-ves)
  (:import-from #:ves-website/builder/code/ves-words
                #:find-word-class #:line-text #:make-line #:make-word #:word-text)
  (:import-from #:ves-website/builder/common/matches #:split-around)
  (:import-from #:ves-website/builder/common/texts #:starts-with)
  (:export #:render-ves))

(in-package #:ves-website/builder/code/ves-code)

(defparameter *token-classes*
  '((:doc . "doc") (:tag . "doc") (:number . "num") (:operator . "op")))

(defparameter *marks* '("?" "!" "$"))

(defun has-layout-words (line is-in-layout)
  (or (scan "\\bat (?:byte|bit) \\d" line)
      (and is-in-layout
           (scan "^\\s*\\w+: .*\\b(?:length|checksum|read|write)\\b" line))))

(defun split-line-words (line)
  "Pairs of the kind of a token and the token as a word of its line."
  (let* ((tokens (split-ves (line-text line)))
         (texts (mapcar #'token-text tokens))
         (first-token (find :space tokens :key #'token-kind :test-not #'eq)))
    (loop for token in tokens
          for before in (cons "" texts)
          for after in (append (rest texts) '(""))
          collect (cons (token-kind token)
                        (make-word :text (token-text token)
                                   :before before
                                   :after after
                                   :is-first (eq token first-token)
                                   :line line)))))

(defun render-text (text)
  "A text with each value in braces set apart."
  (loop for piece in (split-around "\\{[^}]*\\}" text)
        collect (make-span (if (starts-with "{" piece) "hole" "str") piece)))

(defun render-token (kind word)
  "Gives a text or a list of texts."
  (let ((text (word-text word)))
    (cond ((eq kind :text) (render-text text))
          ((eq kind :name) (make-span (find-word-class word) text))
          ((is-one-of *marks* text) (make-span "mark" text))
          (t (make-span (cdr (assoc kind *token-classes*)) text)))))

(defun render-line (text blocks blocks-after)
  (if (open-blocks-doc blocks)
      (list (make-span "doc" text))
      (let ((line (make-line :text text
                             :has-claims (and (open-blocks-claims blocks)
                                              (open-blocks-claims blocks-after))
                             :has-layout (has-layout-words text (open-blocks-layout blocks)))))
        (loop for (kind . word) in (split-line-words line)
              collect (render-token kind word)))))

(defun render-ves (lines)
  "Gives the HTML of each line as a list of texts."
  (let ((blocks (make-open-blocks)))
    (loop for line in lines
          for blocks-after = (find-blocks-after line blocks)
          collect (render-line line blocks blocks-after)
          do (setf blocks blocks-after))))
