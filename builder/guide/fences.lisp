;;;; The fences in the text of a chapter, and the figures that take their place.

(defpackage #:ves-website/builder/guide/fences
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text)
  (:import-from #:ves-website/builder/common/matches #:found-groups #:split-at-matches)
  (:import-from #:ves-website/builder/common/texts
                #:join-texts #:read-options #:split-at-first #:split-words)
  (:import-from #:ves-website/builder/guide/practice #:make-question)
  (:import-from #:ves-website/builder/listings/cases #:make-case)
  (:import-from #:ves-website/builder/listings/listings #:make-listing #:read-option)
  (:import-from #:ves-website/builder/listings/programs #:read-program)
  (:import-from #:ves-website/builder/listings/verdicts #:find-verdict)
  (:export #:put-figures #:take-fences))

(in-package #:ves-website/builder/guide/fences)

(defparameter *fence* "(?sm)^```(\\S+[^\\n]*)\\n(.*?)^```$")
(defparameter *path-to-root* "../")

(defun make-output-listing (language options)
  "The listing of what a program printed."
  (make-listing language
                (read-text (locate "programs/" (read-option "run" options) "/output.txt"))
                options
                (make-hash-table)
                *path-to-root*))

(defun make-file-listing (language options)
  (let ((file (read-option "file" options)))
    (make-listing language
                  (read-program file (read-option "lines" options))
                  options
                  (find-verdict (read-program file))
                  *path-to-root*)))

(defun make-fence-listing (language options source)
  "The options run and file name a program whose output or text the listing shows."
  (cond ((read-option "run" options) (make-output-listing language options))
        ((read-option "file" options) (make-file-listing language options))
        (t (make-listing language source options (find-verdict source) *path-to-root*))))

(defun make-figure (language words source question)
  (cond ((string= language "answer")
         (make-question question
                        (find-verdict question)
                        (string-trim '(#\Space #\Newline) source)))
        ((string= language "case") (make-case words))
        (t (make-fence-listing language (read-options words) source))))

(defun is-question (words)
  (member "ask" (split-words words) :test #'string=))

(defun take-fences (text)
  "Gives the text with a place for each fence, and the figures that go there.
A fence with the word ask is the question for the next fence answer."
  (multiple-value-bind (texts fences) (split-at-matches *fence* text)
    (let ((figures '())
          (question "")
          (pieces (list (first texts))))
      (loop for fence in fences
            for following in (rest texts)
            for (heading source) = (found-groups fence)
            do (multiple-value-bind (language words) (split-at-first " " heading)
                 (cond ((is-question words)
                        (setf question source))

                       (t
                        (push (format nil "~2%HELD~dHELD~2%" (length figures)) pieces)
                        (push (make-figure language words source question) figures))))

               (push following pieces))

      (values (join-texts "" (nreverse pieces)) (nreverse figures)))))

(defun put-figures (body figures)
  (regex-replace-all "<p>HELD(\\d+)HELD</p>"
                     body
                     (lambda (place number)
                       (declare (ignore place))
                       (nth (parse-integer number) figures))
                     :simple-calls t))
