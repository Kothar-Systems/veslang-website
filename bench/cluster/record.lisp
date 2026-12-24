;;;; Runs three boards through every loss and return of one board, and writes cluster.json. The
;;;; word is an empty folder for the projects.

(defpackage #:ves-website/bench/cluster/record
  (:use #:common-lisp)
  (:import-from #:ves-website/bench/build/projects #:build-target-project #:fill-program)
  (:import-from #:ves-website/builder/common/files #:locate #:write-text)
  (:import-from #:ves-website/builder/common/texts #:split-lines #:split-words)
  (:import-from #:ves-website/tools/running/commands #:run-or-stop)
  (:import-from #:ves-website/tools/running/threads #:map-in-parallel)
  (:export #:main))

(in-package #:ves-website/bench/cluster/record)

(defparameter *threads* 3)

;; One board goes or comes at 3,000 ms. BEFORE has one bit for each board that is on until then.
(defstruct change
  before board)

(defun list-changes ()
  (loop for before below 8
        append (loop for board below 3
                     collect (make-change :before before :board board))))

(defun build-recorder (work-folder change)
  (let* ((before (change-before change))
         (after (logxor before (ash 1 (change-board change))))
         (source (fill-program (locate "bench/cluster/main.ves")
                               (list "BEFORE" (format nil "~d" before)
                                     "AFTER" (format nil "~d" after))))
         (folder (format nil "from-~d-board-~d/" before (change-board change))))
    (build-target-project (merge-pathnames folder work-folder)
                          "LinuxX86_64"
                          (list (cons "main.ves" source)))))

(defun record-change (work-folder change)
  "The JSON of a change. Its rows hold a time in ms, a duty and the boards that have it."
  (let* ((output (run-or-stop (list (build-recorder work-folder change))))
         (rows (loop for line in (split-lines output)
                     when (split-words line)
                       collect it)))
    (format nil "{\"before\": ~d, \"board\": ~d, \"changes\": [~{[~{~a~^, ~}]~^, ~}]}"
            (change-before change)
            (change-board change)
            rows)))

(defun main (words)
  (let* ((work-folder (uiop:ensure-directory-pathname (first words)))
         (records (map-in-parallel *threads*
                                   (lambda (change) (record-change work-folder change))
                                   (list-changes))))
    (write-text (locate "bench/numbers/cluster.json")
                (format nil "[~%~{~a~^,~%~}~%]~%" records))

    t))
