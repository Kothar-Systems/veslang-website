;;;; The expected answers of the checksum and the three packet formats.

(defpackage #:ves-website/bench/expected/packets
  (:use #:common-lisp)
  (:import-from #:ves-website/bench/expected/total #:add-to-total #:keep-32-bits #:step-random)
  (:export #:answer-ccsds #:answer-cobs #:answer-crc32 #:answer-ipv4))

(in-package #:ves-website/bench/expected/packets)

(defun make-bytes (count find-byte)
  "The lowest eight bits of what the function gives for each place."
  (coerce (loop for i below count
                collect (ldb (byte 8 0) (funcall find-byte i)))
          'vector))

(defun sum-crc32 (bytes)
  "The CRC of zip files, bit by bit, with the lowest bit first."
  (let ((checksum #xFFFFFFFF))
    (loop for byte across bytes
          do (setf checksum (logxor checksum byte))
             (loop repeat 8
                   do (setf checksum (logxor (ash checksum -1)
                                             (if (oddp checksum) #xEDB88320 0)))))

    (logxor checksum #xFFFFFFFF)))

(defun answer-crc32 (rounds)
  (let ((bytes (make-bytes 256 (lambda (i) (+ (* i 7) 3))))
        (checksum 0))
    (loop repeat rounds
          do (setf (aref bytes 0) (ldb (byte 8 0) checksum)
                   checksum (sum-crc32 bytes)))

    checksum))

(defun sum-header (packet)
  "The Internet checksum of the 20 bytes of an IPv4 header."
  (let* ((total (loop for i below 20 by 2
                      sum (+ (* (aref packet i) 256) (aref packet (1+ i)))))
         (folded (mod total #xFFFF)))
    (- #xFFFF (if (and (zerop folded) (plusp total)) #xFFFF folded))))

(defun write-word (packet place number)
  "Two bytes, the higher one first."
  (setf (aref packet place) (ldb (byte 8 8) number)
        (aref packet (1+ place)) (ldb (byte 8 0) number)))

(defun write-checksum (packet)
  (write-word packet 10 0)
  (write-word packet 10 (sum-header packet)))

(defun make-ipv4-packet (number total)
  "One of eight packets. The time to live of the sixth ends."
  (let ((packet (make-bytes 20 (lambda (i) (+ (* i 13) number total)))))
    (setf (aref packet 0) #x45
          (aref packet 8) (if (= number 5) 1 64))

    (write-word packet 4 (ldb (byte 16 0) total))
    (write-checksum packet)

    packet))

(defun is-long-enough (packet)
  "Whether the length in a header has room for the header."
  (or (plusp (aref packet 2))
      (>= (aref packet 3) 20)))

(defun forward-packet (packet)
  "Gives 1 for a packet that goes on, and 0 for one that is too short or whose time is over."
  (cond ((and (is-long-enough packet) (> (aref packet 8) 1))
         (decf (aref packet 8))
         (write-checksum packet)
         1)

        (t 0)))

(defun answer-ipv4 (rounds)
  (let ((total 0))
    (loop repeat rounds
          for packets = (loop for i below 8
                              collect (make-ipv4-packet i total))
          do (dolist (packet packets)
               (setf total (add-to-total total (forward-packet packet))
                     total (keep-32-bits (+ total
                                            (* (aref packet 10) 256)
                                            (aref packet 11))))))

    total))

(defun encode-cobs (bytes)
  "Each stretch between two zeros gets its length and one more in front."
  (let ((encoded '())
        (stretch '()))
    (flet ((close-stretch ()
             (setf encoded (append encoded (list (1+ (length stretch))) (reverse stretch))
                   stretch '())))
      (loop for byte across bytes
            do (if (zerop byte)
                   (close-stretch)
                   (push byte stretch)))

      (close-stretch)

      encoded)))

(defun sum-differences (frame bytes)
  (reduce #'+ (map 'list #'logxor frame bytes)))

(defun answer-cobs (rounds)
  "The frame keeps the bytes of the round before behind its end."
  (let ((seed 1)
        (total 0)
        (frame (make-array 130 :initial-element 0)))
    (flet ((draw-byte (place)
             (declare (ignore place))
             (setf seed (step-random seed))
             (ldb (byte 4 16) seed)))
      (loop repeat rounds
            do (let* ((bytes (make-bytes 128 #'draw-byte))
                      (encoded (encode-cobs bytes)))
                 (replace frame (append encoded '(0)))

                 (setf total (add-to-total total (length encoded))
                       total (add-to-total total 128)
                       total (keep-32-bits (+ total (sum-differences frame bytes)))))))

    total))

(defun sum-crc16 (bytes)
  (let ((checksum #xFFFF))
    (loop for byte in bytes
          do (setf checksum (logxor checksum (* byte 256)))
             (loop repeat 8
                   for polynomial = (if (logbitp 15 checksum) #x1021 0)
                   do (setf checksum (ldb (byte 16 0)
                                          (logxor (* checksum 2) polynomial)))))

    checksum))

(defun split-words-into-bytes (words)
  (loop for word in words
        collect (ldb (byte 8 8) word)
        collect (ldb (byte 8 0) word)))

(defun answer-ccsds (rounds)
  (let ((total 0))
    (dotimes (i rounds total)
      (let ((head (list #x0923 (logior #xC000 (ldb (byte 14 0) i)) 49))
            (body (make-bytes 48 (lambda (place) (+ (* place 5) total)))))
        (setf total (add-to-total total
                                  (sum-crc16 (append (split-words-into-bytes head)
                                                     (coerce body 'list)))))))))
