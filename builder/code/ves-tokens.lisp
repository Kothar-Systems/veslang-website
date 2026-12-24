;;;; The words and tokens of Ves.

(defpackage #:ves-website/builder/code/ves-tokens
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/code/tokens #:compile-tokens #:split-tokens)
  (:import-from #:ves-website/builder/common/texts #:split-words)
  (:export #:*built-in-types* #:*claim-values* #:*claims* #:*clause-words* #:*keywords*
           #:*layout-words* #:is-one-of #:split-ves))

(in-package #:ves-website/builder/code/ves-tokens)

(defparameter *keywords*
  (split-words
   "type choice record layout journal states reactor interrupt connect module use extern reserve
    check var ghost owns input output on every when wait for in collect
    ret none never true false and or not as if change take copy ref untrusted secret atomic dma
    asm quote of per"))

(defparameter *clause-words* '("cycles" "touches"))

(defparameter *built-in-types*
  (split-words
   "u8 u16 u32 u64 i8 i16 i32 i64 usize isize bool text addr f32 f64 fraction16 fraction32
    fixed32 vector3 fresh name code"))

(defparameter *layout-words*
  (split-words
   "at byte bit width read write acknowledge consume after big little length checksum"))

(defparameter *claims*
  (split-words
   "public vectorized kernel unroll tile decreases cycles stack bytes energy naked region phase
    consteval align linear release zeroed little big priority gap overrun deadline output input
    analog interrupt pins"))

(defparameter *claim-values* (split-words "drop latest fault rising falling both before_dram"))

(defparameter *operators*
  (uiop:strcat "->|::|\\.\\.|\\+%|-%|\\*%|\\+\\||-\\||\\*\\||<<|>>|==|!=|<=|>="
               "|[-+*/%&|^=<>.,:;?!$~(){}\\[\\]]"))

(defparameter *token-rules*
  (compile-tokens
   `((:doc "\"\"\"")
     (:text "\"[^\"\\n]*\"")
     (:tag "@[a-z]+")
     (:number "0x[0-9A-Fa-f_]+|\\d[\\d_]*(?:\\.\\d+)?(?:KiB|MiB|uJ|ms|us|s)?\\b")
     (:name "\\^?[A-Za-z_][A-Za-z0-9_]*")
     (:operator ,*operators*)
     (:space "\\s+")
     (:bad "."))))

(defun is-one-of (words text)
  (and (member text words :test #'string=) t))

(defun split-ves (line)
  (split-tokens *token-rules* line))
