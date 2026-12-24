;;;; The words, tokens and types of C, C++, Rust and Ada.

(defpackage #:ves-website/builder/code/foreign-languages
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:scan)
  (:import-from #:ves-website/builder/code/tokens #:compile-tokens)
  (:import-from #:ves-website/builder/common/texts #:ends-with #:split-words #:starts-with)
  (:export #:find-language #:language-is-type #:language-keywords #:language-normalize-name
           #:language-token-rules))

(in-package #:ves-website/builder/code/foreign-languages)

(defstruct language
  keywords token-rules is-type (normalize-name #'identity))

(defparameter *c-comment* "//.*|/\\*.*?\\*/")

(defparameter *c-number*
  "\\b0x[0-9A-Fa-f_]+[uUlL]*\\b|\\b\\d[\\d_]*(?:[iu]\\d+|[uUlL]+)?\\b")

(defparameter *c-directive* '("kw" "^\\s*#\\w+"))

(defparameter *text*
  "\"[^\"\\n]*\"|<[a-z0-9_/]+(?:\\.h)?>(?=\\s*$)|'[^'\\\\]'(?!\\w)")

(defun make-rules (comment number &optional (directive *c-directive*))
  "Every kind but :name and :space is the class of its token."
  (compile-tokens
   (list (list "doc" comment)
         directive
         (list "str" *text*)
         (list "num" number)
         '(:name "[A-Za-z_]\\w*!?")
         '(:space "\\s+")
         '("op" "."))))

(defun is-c-type (name)
  (or (ends-with "_t" name)
      (scan "^(?:[A-Z][A-Za-z0-9]*[a-z0-9]$|[A-Z]{2,}\\w*$)" name)))

(defun is-rust-type (name)
  (or (upper-case-p (char name 0))
      (scan "^(?:[iu](?:8|16|32|64|size)|bool|str)$" name)))

(defun is-ada-type (name)
  (or (starts-with "Unsigned_" name)
      (member name '("Integer" "String" "Boolean") :test #'string=)))

(defparameter *languages*
  (list
   (cons "c"
         (make-language
          :keywords (split-words
                     "static const volatile unsigned int char void return if else while for struct
                      switch case break default enum typedef long extern sizeof do")
          :token-rules (make-rules *c-comment* *c-number*)
          :is-type #'is-c-type))

   (cons "cpp"
         (make-language
          :keywords (split-words
                     "static const constexpr volatile unsigned int char bool void return if else
                      while for struct class switch case break default enum typedef long extern
                      sizeof template typename auto public private explicit operator static_cast
                      reinterpret_cast static_assert true false this using namespace")
          :token-rules (make-rules *c-comment* *c-number*)
          :is-type #'is-c-type))

   (cons "rust"
         (make-language
          :keywords (split-words
                     "fn let mut const pub extern for in if else while loop match return break impl
                      struct enum use self Self as true false unsafe static type where move ref")
          :token-rules (make-rules "//.*" *c-number* '("mark" "#!?\\[[^\\]]*\\]"))
          :is-type #'is-rust-type))

   (cons "ada"
         (make-language
          :keywords (split-words
                     "package body is begin end procedure function return type array range of
                      constant for loop in reverse while if then elsif else exit when and or xor not
                      mod with use pragma others out new subtype")
          :token-rules (make-rules "--.*" "\\b\\d[\\d_]*(?:#[0-9A-Fa-f_]+#)?\\b")
          :is-type #'is-ada-type
          :normalize-name #'string-downcase))))

(defun find-language (name)
  (cdr (assoc name *languages* :test #'string=)))
