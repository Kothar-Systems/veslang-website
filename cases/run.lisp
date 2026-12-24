;;;; Builds and runs each bug, or those that the words name, and writes cases/said.json.

(defpackage #:ves-website/cases/run
  (:use #:common-lisp)
  (:import-from #:com.inuoe.jzon #:parse)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/json #:field #:list-pairs #:make-object #:write-json)
  (:import-from #:ves-website/cases/other-languages #:*endings* #:record-bug)
  (:import-from #:ves-website/cases/ves-programs #:record-program)
  (:import-from #:ves-website/tools/running/commands #:with-work-folder)
  (:export #:main))

(in-package #:ves-website/cases/run)

(defun find-cases ()
  "The names of the folders that hold a program in Ves."
  (let ((names (loop for path in (directory (locate "cases/*/*.ves"))
                     collect (first (last (pathname-directory path))))))
    (sort (remove-duplicates names :test #'string=) #'string<)))

(defun is-bug (path)
  (and (equal (pathname-name path) "bug")
       (member (pathname-type path) *endings* :test #'equal)))

(defun is-program (path)
  (and (equal (pathname-type path) "ves")
       (string/= (pathname-name path) "build")))

(defun record-file (path work-folder)
  "A pair of the kind of a program and its record, or NIL for another file."
  (cond ((is-bug path) (cons (pathname-type path) (record-bug path work-folder)))
        ((is-program path) (cons (pathname-name path) (record-program path work-folder)))))

(defun add-first-bug (records)
  "The pages show the C as the bug, or the Ada where there is no C."
  (let ((bug (or (assoc "c" records :test #'string=) (assoc "adb" records :test #'string=))))
    (if bug
        (acons "bug" (cdr bug) records)
        records)))

(defun make-sorted-object (pairs)
  (apply #'make-object
         (loop for (name . value) in (sort (copy-list pairs) #'string< :key #'car)
               collect name
               collect value)))

(defun record-case (name)
  "What each tool said about the programs of a case."
  (with-work-folder (work-folder)
    (let ((paths (directory (locate "cases/" name "/*.*"))))
      (make-sorted-object
       (add-first-bug (remove nil (mapcar (lambda (path) (record-file path work-folder))
                                          paths)))))))

(defun read-old-records ()
  "The records as they are, so the cases that nobody runs keep theirs byte for byte."
  (let ((path (locate "cases/said.json")))
    (if (probe-file path)
        (list-pairs (parse path))
        '())))

(defun print-verdicts (name records)
  (format t "~12a ~{~16a~^ | ~}~%"
          name
          (loop for ending in *endings*
                for record = (field records ending)
                collect (if record (field record "verdict") ""))))

(defun pick-cases (words)
  "The cases that the words name, or all."
  (let* ((names (find-cases))
         (unknown-names (set-difference words names :test #'string=)))
    (when unknown-names
      (error "there is no case ~{~a~^, ~}" unknown-names))

    (or words names)))

(defun main (words)
  (let* ((new-records (loop for name in (pick-cases words)
                            collect (cons name (record-case name))))
         (kept-records (remove-if (lambda (pair)
                                    (assoc (car pair) new-records :test #'string=))
                                  (read-old-records))))
    (write-json (locate "cases/said.json")
                (make-sorted-object (append new-records kept-records)))

    (loop for (name . records) in new-records
          do (print-verdicts name records))

    t))
