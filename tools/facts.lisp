;;;; Tries the sentences in tools/facts, or only those of the chapters that the words name.

(defpackage #:ves-website/tools/facts
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:register-groups-bind)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text)
  (:import-from #:ves-website/builder/common/texts
                #:cut-start #:holds #:join-texts #:replace-text #:split-at-first #:split-lines
                #:starts-with)
  (:import-from #:ves-website/builder/guide/sources #:locate-chapter)
  (:import-from #:ves-website/tools/running/commands #:with-work-folder)
  (:import-from #:ves-website/tools/running/threads #:map-in-parallel)
  (:import-from #:ves-website/tools/running/ves-projects
                #:*board-build* #:*linux-build* #:build-error-code #:build-error-line
                #:build-error-text #:build-listings #:build-project #:read-sample #:run-project
                #:write-project)
  (:export #:main))

(in-package #:ves-website/tools/facts)

(defparameter *threads* 3)

(defstruct fact
  chapter sentence wanted level program)

(defun read-fact (chapter entry)
  "The first line is the sentence, the second the wanted result, and the rest the program."
  (multiple-value-bind (sentence rest) (split-at-first (string #\Newline) entry)
    (multiple-value-bind (result program) (split-at-first (string #\Newline) rest)
      (register-groups-bind (wanted level)
          ("^(.*?)(?:; (Flow|Errors|Contracts|Timing))?$" result)
        (make-fact :chapter chapter
                   :sentence sentence
                   :wanted wanted
                   :level (or level "Errors")
                   :program (string-trim '(#\Newline) program))))))

(defun read-facts (path)
  (loop for entry in (rest (cl-ppcre:split "(?m)^=== " (read-text path)))
        collect (read-fact (pathname-name path) entry)))

(defun print-text (program)
  "What a program prints on one line, or the first line of what the build says."
  (with-work-folder (folder)
    (write-project folder
                   *linux-build*
                   (list (cons "main.ves" (format nil "~a~2%~a" program (read-sample "printer")))))

    (multiple-value-bind (message code) (build-project folder)
      (if (zerop code)
          (string-trim " /" (join-texts " / " (split-lines (run-project folder))))
          (first (split-lines message))))))

(defun describe-build (program build)
  (multiple-value-bind (code errors) (build-listings (list program) build)
    (let ((fault (first errors)))
      (cond ((zerop code) "builds")
            ((null fault) "stops with no code")
            (t (format nil "stops ~a (~a, line ~d)"
                       (build-error-code fault)
                       (build-error-text fault)
                       (build-error-line fault)))))))

(defun is-wanted (result wanted)
  (if (starts-with "says " wanted)
      (holds (cut-start "says " wanted) result)
      (or (string= result wanted)
          (starts-with (uiop:strcat wanted " ") result))))

(defun find-print-fault (fact)
  (let ((text (print-text (fact-program fact)))
        (wanted (fact-wanted fact)))
    (unless (string= text (string-trim " " (cut-start "prints" wanted)))
      (format nil "wanted ~a, found ~a" wanted text))))

(defun find-build-fault (fact)
  (let* ((level (uiop:strcat "proof = " (fact-level fact)))
         (wanted (fact-wanted fact))
         (results (loop for build in (list *linux-build* *board-build*)
                        for leveled-build = (replace-text build "proof = Errors" level)
                        collect (describe-build (fact-program fact) leveled-build))))
    (unless (some (lambda (result) (is-wanted result wanted)) results)
      (format nil "wanted ~a, found ~{~a~^ and ~}" wanted results))))

(defun find-fault (fact)
  "What is wrong with a sentence, or NIL if it holds."
  (let ((chapter (read-text (locate-chapter (fact-chapter fact)))))
    (cond ((not (holds (fact-sentence fact) chapter)) "is not in the chapter")
          ((starts-with "prints" (fact-wanted fact)) (find-print-fault fact))
          (t (find-build-fault fact)))))

(defun list-facts (chapters)
  (loop for path in (sort (directory (locate "tools/facts/**/*.txt"))
                         #'string<
                         :key #'pathname-name)
        when (or (null chapters)
                 (member (pathname-name path) chapters :test #'string=))
          append (read-facts path)))

(defun main (chapters)
  (let* ((facts (list-facts chapters))
         (faults (map-in-parallel *threads* #'find-fault facts)))
    (loop for fact in facts
          for fault in faults
          when fault
            do (format t "~a: ~a~%    ~a~%" (fact-chapter fact) (fact-sentence fact) fault))

    (format t "~d of ~d sentences hold~%" (count nil faults) (length facts))

    (notany #'identity faults)))
