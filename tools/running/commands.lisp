;;;; Runs other programs and gives what they wrote.

(defpackage #:ves-website/tools/running/commands
  (:use #:common-lisp)
  (:export #:make-work-folder #:run-command #:run-or-stop #:with-work-folder #:write-word))

(in-package #:ves-website/tools/running/commands)

(defparameter *time-is-up* 124)
(defparameter *longest-complaint* 1500)

(defun write-word (word)
  (if (pathnamep word)
      (uiop:native-namestring word)
      (princ-to-string word)))

(defun run-command (words &key folder seconds input)
  "Gives what the program wrote, its errors last, and its exit code, or NIL when time ran out.
A program that a signal ended has 128 and the number of the signal as its code."
  (multiple-value-bind (output errors code)
      (uiop:run-program (append (and seconds (list "timeout" (write-word seconds)))
                                (mapcar #'write-word words))
                        :directory folder
                        :input (and input (make-string-input-stream input))
                        :output :string
                        :error-output :string
                        :ignore-error-status t)
    (values (uiop:strcat output errors)
            (if (and seconds (= code *time-is-up*)) nil code))))

(defun run-or-stop (words &key folder seconds input)
  "Gives what the program wrote, and stops with an error when it failed."
  (multiple-value-bind (output code)
      (run-command words :folder folder :seconds seconds :input input)
    (unless (eql code 0)
      (error "~a ended with ~a: ~a"
             (write-word (first words))
             (or code "no answer in time")
             (subseq output 0 (min (length output) *longest-complaint*))))

    output))

(defun make-work-folder ()
  "Lets mktemp choose the name, since many threads and programs ask for one at a time."
  (let ((path (string-trim '(#\Newline) (run-or-stop '("mktemp" "-d" "-t" "ves-website-XXXXXX")))))
    (uiop:ensure-directory-pathname path)))

(defmacro with-work-folder ((folder) &body body)
  "Runs the body with an empty folder, which goes away behind it."
  `(let ((,folder (make-work-folder)))
     (unwind-protect (progn ,@body)
       (uiop:delete-directory-tree ,folder :validate t :if-does-not-exist :ignore))))
