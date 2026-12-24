;;;; The colors of code in C, C++, Rust and Ada.

(defpackage #:ves-website/builder/code/foreign-code
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/code/foreign-languages
                #:language-is-type #:language-keywords #:language-normalize-name
                #:language-token-rules)
  (:import-from #:ves-website/builder/code/spans #:make-span)
  (:import-from #:ves-website/builder/code/tokens #:split-tokens #:token-kind #:token-text)
  (:export #:render-foreign-line))

(in-package #:ves-website/builder/code/foreign-code)

(defun find-name-class (language name following)
  (let ((plain-name (funcall (language-normalize-name language) name)))
    (cond ((member plain-name (language-keywords language) :test #'string=) "kw")
          ((funcall (language-is-type language) name) "type")
          ((string= following "(") "fn"))))

(defun find-token-class (language token following)
  (case (token-kind token)
    (:name (find-name-class language (token-text token) following))
    (:space nil)
    (t (token-kind token))))

(defun render-foreign-line (line language)
  (let* ((tokens (split-tokens (language-token-rules language) line))
         (texts (mapcar #'token-text tokens)))
    (loop for token in tokens
          for following in (append (rest texts) '(""))
          collect (make-span (find-token-class language token following) (token-text token)))))
