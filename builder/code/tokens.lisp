;;;; Splits code into tokens by a list of patterns.

(defpackage #:ves-website/builder/code/tokens
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:create-scanner)
  (:import-from #:ves-website/builder/common/matches #:find-matches #:found-groups #:found-text)
  (:import-from #:ves-website/builder/common/texts #:join-texts)
  (:export #:compile-tokens #:make-token #:split-tokens #:token-kind #:token-text))

(in-package #:ves-website/builder/code/tokens)

(defstruct token
  kind text)

(defstruct token-rules
  scanner kinds)

(defun compile-tokens (rules)
  "Each rule is a list of a kind and its pattern, which may hold no group that captures."
  (let ((groups (loop for (nil pattern) in rules
                      collect (format nil "(~a)" pattern))))
    (make-token-rules :scanner (create-scanner (join-texts "|" groups))
                      :kinds (mapcar #'first rules))))

(defun read-token (rules match)
  (let ((place (position-if #'identity (found-groups match))))
    (make-token :kind (nth place (token-rules-kinds rules))
                :text (found-text match))))

(defun split-tokens (rules text)
  (mapcar (lambda (match) (read-token rules match))
          (find-matches (token-rules-scanner rules) text)))
