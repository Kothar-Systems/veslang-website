;;;; The expected answers of the filter, the matrix, the sort, the controller and the sine.

(defpackage #:ves-website/bench/expected-numbers
  (:use #:common-lisp)
  (:import-from #:ves-website/bench/expected-total #:add-to-total #:step-random)
  (:export #:answer-cordic #:answer-fir #:answer-heapsort #:answer-matrix #:answer-pid))

(in-package #:ves-website/bench/expected-numbers)

(defparameter *half-taps* '(-120 -310 -280 410 1890 3950 5870 6970))
(defparameter *fir-taps* (append *half-taps* (reverse *half-taps*)))
(defparameter *cordic-steps* 24)
(defparameter *cordic-one* (expt 2 28))

(defun clamp-value (value limit)
  (max (- limit) (min limit value)))

(defun make-random-numbers (count seed)
  "Numbers of 32 bits, each made from the one before it."
  (loop repeat count
        for number = (step-random seed) then (step-random number)
        collect number))

(defun make-samples (count)
  (map 'vector
       (lambda (number) (- (ldb (byte 15 16) number) 16384))
       (make-random-numbers count 1)))

(defun filter-sample (samples place)
  (let ((whole (loop for tap in *fir-taps*
                     for i from place
                     sum (* tap (aref samples i)))))
    (max -32768 (min 32767 (floor (+ whole 16384) 32768)))))

(defun answer-fir (rounds)
  (let ((samples (make-samples 80))
        (total 0))
    (dotimes (i rounds total)
      (let ((filtered (coerce (loop for place below 64
                                    collect (filter-sample samples place))
                              'vector)))
        (loop for value across filtered
              do (setf total (add-to-total total (mod value 65536))))

        (setf (aref samples (mod i 64)) (aref filtered (mod (+ i 7) 64)))))))

(defun make-matrix (find-item)
  "Six rows with six numbers. The function gets the row and the column."
  (let ((matrix (make-array '(6 6))))
    (dotimes (i 6 matrix)
      (dotimes (j 6)
        (setf (aref matrix i j) (funcall find-item i j))))))

(defun find-identity (i j)
  "One in 16.16 fixed point on the diagonal, and 0 beside it."
  (if (= i j) 65536 0))

(defun multiply-item (left right i j)
  (ash (loop for k below 6
             sum (* (aref left i k) (aref right k j)))
       -16))

(defun answer-matrix (rounds)
  (let ((left (make-matrix (lambda (i j) (* (- (mod (+ (* i 5) (* j 3)) 11) 5) 1800))))
        (right (make-matrix #'find-identity))
        (total 0))
    (loop repeat rounds
          do (let ((product (make-matrix (lambda (i j) (multiply-item left right i j)))))
               (dotimes (i 36)
                 (setf total (add-to-total total (row-major-aref product i))
                       (row-major-aref left i) (- (mod total #x4000) #x2000)))

               (setf right (make-matrix (lambda (i j)
                                          (+ (aref product i j) (find-identity i j)))))))

    total))

(defun answer-heapsort (rounds)
  (let ((seed 1)
        (total 0))
    (loop repeat rounds
          do (let* ((numbers (make-random-numbers 128 seed))
                    (sorted (sort (mapcar (lambda (number) (ash number -16)) numbers) #'<)))
               (setf seed (first (last numbers)))

               (loop for (number) on sorted by (lambda (rest) (nthcdr 16 rest))
                     do (setf total (add-to-total total number)))))

    total))

;; The state of the controller and of the motor that it drives.
(defstruct motor
  (position 0) (velocity 0) (integral 0) (last-error 0))

(defun step-motor (motor target)
  (let* ((error (- target (motor-position motor)))
         (integral (clamp-value (+ (motor-integral motor) error) 200000))
         (output (+ (* 600 error)
                    (* 10 integral)
                    (* 900 (- error (motor-last-error motor)))))
         (drive (clamp-value (ash output -10) 4000)))
    (setf (motor-integral motor) integral
          (motor-last-error motor) error)

    (incf (motor-velocity motor) (ash (- drive (motor-velocity motor)) -3))

    (setf (motor-position motor)
          (clamp-value (+ (motor-position motor) (ash (motor-velocity motor) -4)) 20000))))

(defun answer-pid (rounds)
  (let ((motor (make-motor))
        (total 0))
    (dotimes (i rounds total)
      (loop repeat 100
            do (setf total (add-to-total total (step-motor motor (if (oddp i) -8000 8000))))))))

(defun rotate-by-steps (angle step-angles gain)
  "The sine of an angle by CORDIC, in units of 2 to the power of minus 28."
  (let ((across gain)
        (height 0)
        (rest angle))
    (loop for step-angle in step-angles
          for i from 0
          for sign = (if (minusp rest) -1 1)
          do (decf rest (* sign step-angle))
             (psetf across (- across (* sign (ash height (- i))))
                    height (+ height (* sign (ash across (- i))))))

    height))

(defun check-sine (angle sine)
  "CORDIC works up to a quarter turn, and there it has to be right to six digits."
  (let ((true-sine (sin (/ (float angle 1d0) *cordic-one*))))
    (when (and (< (abs angle) (* 1.57d0 *cordic-one*))
               (> (abs (- (/ (float sine 1d0) *cordic-one*) true-sine)) 1d-6))
      (error "the sine of ~d is wrong" angle))))

(defun list-step-angles ()
  (loop for i below *cordic-steps*
        collect (round (rational (* (atan (expt 2d0 (- i))) *cordic-one*)))))

(defun find-gain ()
  (round (rational (* (reduce #'* (loop for i below *cordic-steps*
                                        collect (expt (+ 1 (expt 4d0 (- i))) -0.5d0)))
                      *cordic-one*))))

(defun answer-cordic (rounds)
  (let ((step-angles (list-step-angles))
        (gain (find-gain))
        (total 0))
    (loop repeat rounds
          do (loop repeat 16
                   for angle from (- (ldb (byte 16 0) total) 400000000) by 50000000
                   for sine = (rotate-by-steps angle step-angles gain)
                   do (check-sine angle sine)
                      (setf total (add-to-total total sine))))

    total))
