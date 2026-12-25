;;;; The file with every result, for the script of the results page.

(defpackage #:ves-website/builder/benchmarks/results-index
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/benchmarks/jobs #:*jobs* #:job-name #:job-title)
  (:import-from #:ves-website/builder/benchmarks/platforms #:*platforms*)
  (:import-from #:ves-website/builder/benchmarks/results #:*results* #:count-bytes #:count-work)
  (:import-from #:ves-website/builder/common/files #:locate #:write-text)
  (:import-from #:ves-website/builder/common/json #:field #:quote-json)
  (:import-from #:ves-website/builder/common/numbers #:divide)
  (:import-from #:ves-website/builder/version #:*version*)
  (:export #:write-results-index))

(in-package #:ves-website/builder/benchmarks/results-index)

(defparameter *modes*
  `(("current" . ,(uiop:strcat "version " *version*))
    ("opt-level=3" . "rustc opt-level=3") ("opt-level=z" . "rustc opt-level=z")))

(defparameter *opening*
  "/* Written by site.lisp from bench/numbers/. A row holds the places of the program, the
platform and the build in the lists below, then bytes, work and how many times the best. */
window.VES_RESULTS = ")

(defun write-list (items)
  (format nil "[~{~a~^,~}]" items))

(defun write-pairs (pairs)
  (write-list (loop for (name . words) in pairs
                    collect (write-list (list (quote-json name) (quote-json words))))))

(defun make-place-key (result)
  (format nil "~a ~a" (field result "job") (field result "platform")))

(defun find-least-work ()
  "The least work of each program on each platform."
  (let ((least-work (make-hash-table :test #'equal)))
    (dolist (result *results*)
      (let ((key (make-place-key result))
            (work (count-work result)))
        (when work
          (setf (gethash key least-work) (min work (gethash key least-work work))))))

    least-work))

(defun compare-with-best (result least-work)
  "How many hundredths of the least work the build takes, or NIL where nobody counted. Only the
least itself gives 100."
  (let ((work (count-work result))
        (least (gethash (make-place-key result) least-work)))
    (cond ((null work) nil)
          ((= work least) 100)
          (t (max 101 (nth-value 0 (round (* (rational (divide work least)) 100))))))))

(defun write-hundredths (hundredths)
  "The number as JSON writes it, with no zero at its end but the first behind the point."
  (if hundredths
      (multiple-value-bind (whole part) (floor hundredths 100)
        (let ((digits (string-right-trim "0" (format nil "~2,'0d" part))))
          (format nil "~d.~a" whole (if (string= digits "") "0" digits))))
      "0"))

(defun is-build-before (one other)
  "The order of two pairs of a language and a mode."
  (or (string< (car one) (car other))
      (and (string= (car one) (car other))
           (string< (cdr one) (cdr other)))))

(defun list-builds ()
  (let ((builds (loop for result in *results*
                      collect (cons (field result "language") (field result "mode")))))
    (sort (remove-duplicates builds :test #'equal) #'is-build-before)))

(defun find-place (name pairs)
  (position name pairs :key #'car :test #'string=))

(defun make-result-row (result jobs platforms builds least-work)
  "The places of its names in the lists, so the file holds a name once, and its figures."
  (list (find-place (field result "job") jobs)
        (find-place (field result "platform") platforms)
        (position (cons (field result "language") (field result "mode")) builds :test #'equal)
        (count-bytes result)
        (or (count-work result) 0)
        (compare-with-best result least-work)))

(defun is-row-before (one other)
  (loop for number in one
        for other-number in other
        when (< (or number 0) (or other-number 0))
          return t
        when (> (or number 0) (or other-number 0))
          return nil))

(defun list-result-rows (jobs platforms builds)
  (let ((least-work (find-least-work)))
    (stable-sort (loop for result in *results*
                       collect (make-result-row result jobs platforms builds least-work))
                 #'is-row-before)))

(defun write-row (row)
  (write-list (append (butlast row)
                      (list (write-hundredths (first (last row)))))))

(defun name-kinds (builds)
  (loop for (language . mode) in builds
        collect (cons language (or (cdr (assoc mode *modes* :test #'string=)) mode))))

(defun list-platforms ()
  "Pairs of a platform with results and its name."
  (remove-if-not (lambda (pair)
                   (find (car pair) *results*
                         :key (lambda (result) (field result "platform"))
                         :test #'string=))
                 *platforms*))

(defun write-names (jobs platforms builds)
  "The lists of names, up to the bracket that would close them."
  (format nil "{\"jobs\":~a,\"platforms\":~a,\"kinds\":~a"
          (write-pairs jobs)
          (write-pairs platforms)
          (write-pairs (name-kinds builds))))

(defun write-results-index ()
  (let ((jobs (loop for job in *jobs*
                    collect (cons (job-name job) (job-title job))))
        (platforms (list-platforms))
        (builds (list-builds)))
    (write-text (locate "web/scripts/results_data.js")
                (format nil "~a~a,\"rows\":[~%~{~a~^,~%~}~%]};~%"
                        *opening*
                        (write-names jobs platforms builds)
                        (mapcar #'write-row (list-result-rows jobs platforms builds))))))
