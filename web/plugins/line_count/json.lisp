;;;; Reads and writes JSON.
;;;;
;;;; An object is a list that begins with :object and goes on with a pair for each member, an array
;;;; is a vector, a text is a string, and :true, :false and :null stand for themselves.

(defpackage :json
  (:use :cl)
  (:export #:parse #:print-to-text #:object #:find-member #:has-member))

(in-package :json)

(defun object (&rest names-and-values)
  "An object with these members, in this order."
  (cons :object
        (loop for (name value) on names-and-values by #'cddr
              collect (cons name value))))

(defun has-member (value name)
  (and (consp value) (assoc name (rest value) :test #'equal) t))

(defun find-member (value &rest steps)
  "The value inside this one that names and indexes lead to, or NIL where there is none."
  (dolist (step steps value)
    (setf value
          (cond
            ((and (integerp step) (vectorp value) (< step (length value))) (aref value step))
            ((and (stringp step) (consp value)) (cdr (assoc step (rest value) :test #'equal)))
            (t (return nil))))))

;;; Reading

(defstruct (source (:constructor make-source (text)))
  (text "" :type simple-string)
  (place 0 :type fixnum))

(defun fail (source words)
  (error "~a at letter ~d" words (source-place source)))

(defun peek (source)
  "The next letter, or a zero letter at the end."
  (let ((text (source-text source))
        (place (source-place source)))
    (if (< place (length text))
        (schar text place)
        (code-char 0))))

(defun take (source)
  (prog1 (peek source)
    (incf (source-place source))))

(defun skip-blanks (source)
  (loop while (member (peek source) '(#\Space #\Tab #\Newline #\Return))
        do (take source)))

(defun expect (source letter)
  (unless (char= (take source) letter)
    (fail source (format nil "no ~a" letter))))

(defun read-word (source word value)
  (loop for letter across word
        do (expect source letter))

  value)

(defun read-code (source)
  "The number of four hexadecimal digits."
  (let ((number 0))
    (dotimes (index 4 number)
      (setf number (+ (* number 16)
                      (or (digit-char-p (take source) 16) (fail source "no hexadecimal digit")))))))

(defun read-escaped-code (source)
  "The letter of \\u and what follows. Two halves of a pair are one letter."
  (let ((code (read-code source)))
    (if (and (<= #xD800 code #xDBFF) (char= (peek source) #\\))
        (progn
          (expect source #\\)
          (expect source #\u)
          (code-char (+ #x10000 (ash (- code #xD800) 10) (- (read-code source) #xDC00))))
        (code-char code))))

(defun read-escape (source)
  (let ((letter (take source)))
    (case letter
      (#\n #\Newline)
      (#\t #\Tab)
      (#\r #\Return)
      (#\b #\Backspace)
      (#\f #\Page)
      (#\u (read-escaped-code source))
      ((#\" #\\ #\/) letter)
      (t (fail source "an unknown escape")))))

(defun read-text (source)
  (expect source #\")

  (with-output-to-string (text)
    (loop
      (when (>= (source-place source) (length (source-text source)))
        (fail source "a text without an end"))

      (let ((letter (take source)))
        (case letter
          (#\" (return))
          (#\\ (write-char (read-escape source) text))
          (t (write-char letter text)))))))

(defun number-letter-p (letter)
  (or (digit-char-p letter) (find letter "+-.eE")))

(defun read-number (source)
  (let* ((start (source-place source))
         (end (or (position-if-not #'number-letter-p (source-text source) :start start)
                  (length (source-text source))))
         (letters (subseq (source-text source) start end)))
    (when (= start end)
      (fail source "no value"))

    (setf (source-place source) end)

    (if (find-if (lambda (letter) (find letter ".eE")) letters)
        (let ((*read-default-float-format* 'double-float)
              (*read-eval* nil))
          (read-from-string letters))
        (parse-integer letters))))

(defun read-members (source closing read-one)
  "What stands between commas up to the closing letter."
  (take source)
  (skip-blanks source)

  (if (char= (peek source) closing)
      (progn (take source) '())
      (loop collect (funcall read-one source)
            do (skip-blanks source)
            until (char= (peek source) closing)
            do (expect source #\,)
            finally (take source))))

(defun read-pair (source)
  (skip-blanks source)

  (let ((name (read-text source)))
    (skip-blanks source)
    (expect source #\:)
    (cons name (read-value source))))

(defun read-value (source)
  (skip-blanks source)

  (case (peek source)
    (#\{ (cons :object (read-members source #\} #'read-pair)))
    (#\[ (coerce (read-members source #\] #'read-value) 'simple-vector))
    (#\" (read-text source))
    (#\t (read-word source "true" :true))
    (#\f (read-word source "false" :false))
    (#\n (read-word source "null" :null))
    (t (read-number source))))

(defun parse (text)
  "The value of a JSON text. Anything but blanks after it is a fault."
  (let* ((source (make-source (coerce text 'simple-string)))
         (value (read-value source)))
    (skip-blanks source)

    (when (< (source-place source) (length text))
      (fail source "more than one value"))

    value))

;;; Writing

(defun write-text (text stream)
  (write-char #\" stream)

  (loop for letter across text
        do (cond
             ((char= letter #\") (write-string "\\\"" stream))
             ((char= letter #\\) (write-string "\\\\" stream))
             ((char= letter #\Newline) (write-string "\\n" stream))
             ((< (char-code letter) 32) (format stream "\\u~(~4,'0x~)" (char-code letter)))
             (t (write-char letter stream))))

  (write-char #\" stream))

(defun write-separated (items stream write-one)
  (loop for item in items
        for first = t then nil
        do (unless first
             (write-char #\, stream))

           (funcall write-one item stream)))

(defun write-pair (pair stream)
  (write-text (car pair) stream)
  (write-char #\: stream)
  (write-value (cdr pair) stream))

(defun write-value (value stream)
  (etypecase value
    ((eql :true) (write-string "true" stream))
    ((eql :false) (write-string "false" stream))
    ((eql :null) (write-string "null" stream))
    (string (write-text value stream))
    (integer (format stream "~d" value))
    (real (format stream "~f" (coerce value 'double-float)))
    (vector
     (write-char #\[ stream)
     (write-separated (coerce value 'list) stream #'write-value)
     (write-char #\] stream))
    (cons
     (write-char #\{ stream)
     (write-separated (rest value) stream #'write-pair)
     (write-char #\} stream))))

(defun print-to-text (value)
  (with-output-to-string (stream)
    (write-value value stream)))
