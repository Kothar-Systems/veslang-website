;;;; The expected answer of each benchmark, worked out apart from the programs.

(defpackage #:ves-website/bench/expected/answers
  (:use #:common-lisp)
  (:import-from #:ves-website/bench/expected/ciphers
                #:answer-aes128 #:answer-chacha20 #:answer-sha256)
  (:import-from #:ves-website/bench/expected/numbers
                #:answer-cordic #:answer-fir #:answer-heapsort #:answer-matrix #:answer-pid)
  (:import-from #:ves-website/bench/expected/packets
                #:answer-ccsds #:answer-cobs #:answer-crc32 #:answer-ipv4)
  (:export #:*job-names* #:format-answer #:main))

(in-package #:ves-website/bench/expected/answers)

(defparameter *answers*
  '(("crc32" . answer-crc32) ("sha256" . answer-sha256) ("aes128" . answer-aes128)
    ("chacha20" . answer-chacha20) ("fir" . answer-fir) ("matrix" . answer-matrix)
    ("heapsort" . answer-heapsort) ("ipv4" . answer-ipv4) ("cobs" . answer-cobs)
    ("ccsds" . answer-ccsds) ("pid" . answer-pid) ("cordic" . answer-cordic)))

;; Answers that a standard prints: FIPS 197 and RFC 8439.
(defparameter *known-answers* '(("aes128" . "69C4E0D8") ("chacha20" . "E4E7F110")))

(defparameter *job-names* (mapcar #'car *answers*))

(defun format-answer (job rounds)
  "The eight digits that a right program prints after so many rounds."
  (format nil "~8,'0x" (funcall (cdr (assoc job *answers* :test #'string=)) rounds)))

(defun main (words)
  (declare (ignore words))
  (dolist (job *job-names*)
    (format t "~a~{ ~a~}~%" job (loop for rounds in '(1 3 9)
                                      collect (format-answer job rounds))))

  (loop for (job . answer) in *known-answers*
        always (string= answer (format-answer job 1))))
