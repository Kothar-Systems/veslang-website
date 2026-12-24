;;;; The expected answers of the hash and the two ciphers, which the tool of OpenSSL works out.

(defpackage #:ves-website/bench/expected/ciphers
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:read-bytes #:write-bytes)
  (:import-from #:ves-website/tools/running/commands #:run-or-stop #:with-work-folder)
  (:export #:answer-aes128 #:answer-chacha20 #:answer-sha256))

(in-package #:ves-website/bench/expected/ciphers)

(defparameter *aes-key* "000102030405060708090a0b0c0d0e0f")

;; The counter of the first block and the nonce, from the test vector of RFC 8439.
(defparameter *chacha-start* "01000000000000090000004a00000000")

(defun ask-openssl (bytes words)
  "Gives the bytes that the tool makes of these."
  (with-work-folder (folder)
    (let ((input (merge-pathnames "input" folder))
          (output (merge-pathnames "output" folder)))
      (write-bytes input bytes)
      (run-or-stop (append '("openssl") words (list "-out" output "-in" input)))

      (read-bytes output))))

(defun write-hexadecimal (bytes)
  (format nil "~(~{~2,'0x~}~)" (coerce bytes 'list)))

(defun hash-bytes (bytes)
  (with-work-folder (folder)
    (let ((input (merge-pathnames "input" folder))
          (output (merge-pathnames "output" folder)))
      (write-bytes input bytes)
      (run-or-stop (list "openssl" "dgst" "-sha256" "-binary" "-out" output input))

      (read-bytes output))))

(defun encrypt-aes (block)
  (ask-openssl block (list "enc" "-aes-128-ecb" "-nopad" "-K" *aes-key*)))

(defun make-stream (key)
  "The first block of the key stream of ChaCha20."
  (ask-openssl (make-array 64 :initial-element 0)
               (list "enc" "-chacha20" "-K" (write-hexadecimal key) "-iv" *chacha-start*)))

(defun read-big-word (bytes)
  "The first four bytes as a number whose highest byte comes first."
  (reduce (lambda (number byte) (+ (* number 256) byte)) (subseq bytes 0 4)))

(defun count-up (length)
  (coerce (loop for i below length collect i) 'vector))

(defun repeat-step (step start rounds)
  (let ((state start))
    (loop repeat rounds
          do (setf state (funcall step state)))

    state))

(defun answer-sha256 (rounds)
  (read-big-word (repeat-step #'hash-bytes (make-array 32 :initial-element 0) rounds)))

(defun answer-aes128 (rounds)
  "The first block is the one of FIPS 197: 00, 11, 22 and so on."
  (let ((block (map 'vector (lambda (i) (* i 17)) (count-up 16))))
    (read-big-word (repeat-step #'encrypt-aes block rounds))))

(defun answer-chacha20 (rounds)
  "The first half of each block is the key of the next one."
  (let ((stream (repeat-step (lambda (stream) (make-stream (subseq stream 0 32)))
                             (count-up 64)
                             rounds)))
    (read-big-word (reverse (subseq stream 0 4)))))
