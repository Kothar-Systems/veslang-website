;;;; Reads the cycles and the stack of common library calls from what the build says about them,
;;;; and writes bench/numbers/library_cost.json. The word is an empty folder for the projects.

(defpackage #:ves-website/bench/library_cost/measure
  (:use #:common-lisp)
  (:import-from #:ves-website/bench/build/projects #:fill-program)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text)
  (:import-from #:ves-website/builder/common/json #:field #:make-object #:write-json)
  (:import-from #:ves-website/builder/common/matches #:find-matches #:found-groups)
  (:import-from #:ves-website/tools/running/commands #:run-command)
  (:import-from #:ves-website/tools/running/ves-projects #:find-compiler #:write-project)
  (:export #:main))

(in-package #:ves-website/bench/library_cost/measure)

;; The function of main.ves that holds a call, the call, and what it does.
(defparameter *calls*
  '(("push_one" "Queue::push" "Puts one item into a queue of 8")
    ("pop_one" "Queue::pop" "Takes the next one out")
    ("sort_16" "List::sort" "Sorts 16 numbers")
    ("find_in_16" "Map::find" "Finds a value among 16 keys")
    ("has_in_16" "Set::has" "Looks for an item among 16")
    ("smooth_one" "Filter::smooth" "Smooths one reading")
    ("median_of_5" "Filter::median" "Gives the middle of 5 readings")
    ("pid_step" "PID::step" "Works out the next output")
    ("date_of" "Date::from_seconds" "Turns seconds into a date")
    ("number_to_line" "Text::add_number" "Writes a number into a line of text")
    ("number_from_line" "Text::read_number" "Reads a number from a line of 32 letters")
    ("sine_of" "Float32::sine" "Gives the sine of an angle")
    ("crc32_of_64" "Checksum::crc32" "Sums up 64 bytes")))

(defun build-with-limit (folder limit)
  "Builds the calls with a limit of 1, so that the build refuses each and names its cost."
  (let ((source (fill-program (locate "bench/library_cost/main.ves")
                              (list "LIMIT 1" (uiop:strcat limit " 1")))))
    (write-project folder
                   (read-text (locate "cases/chip/build.ves"))
                   (list (cons "main.ves" source)))

    (nth-value 0 (run-command (list (find-compiler) "build" folder "all")))))

(defun read-costs (work-folder limit)
  "Pairs of a function and its cost."
  (let ((message (build-with-limit (merge-pathnames (uiop:strcat limit "/") work-folder) limit))
        (pattern "(?m)^error\\[V042[04]\\]: (\\w+) (?:can take|needs|takes) ([\\d,]+) "))
    (loop for match in (find-matches pattern message)
          collect (destructuring-bind (name count) (found-groups match)
                    (cons name (parse-integer (remove #\, count)))))))

;; No call here takes a tenth of a second. A larger bound is a fault of the compiler.
(defparameter *largest-cost* 1000000)

(defun find-cost (costs limit name)
  "The build accepts a call that needs no stack, so it says nothing about it."
  (let ((cost (or (cdr (assoc name costs :test #'string=))
                  (and (string= limit "stack") 0)
                  (error "the build says nothing about the ~a of ~a" limit name))))
    (when (> cost *largest-cost*)
      (error "~a can't take ~:d ~a" name cost limit))

    cost))

(defun main (words)
  (let* ((work-folder (uiop:ensure-directory-pathname (first words)))
         (cycles (read-costs work-folder "cycles"))
         (stacks (read-costs work-folder "stack"))
         (rows (loop for (name call about) in *calls*
                     collect (make-object "call" call
                                          "about" about
                                          "cycles" (find-cost cycles "cycles" name)
                                          "stack" (find-cost stacks "stack" name)))))
    (write-json (locate "bench/numbers/library_cost.json") rows)

    (dolist (row rows)
      (format t "~20a ~8:d cycles ~4d bytes~%"
              (field row "call") (field row "cycles") (field row "stack")))

    t))
