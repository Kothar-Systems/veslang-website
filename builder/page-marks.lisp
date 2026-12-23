;;;; The marks in the texts of the main pages, such as {{case key}}, and what takes their place.

(defpackage #:ves-website/builder/page-marks
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all #:split)
  (:import-from #:ves-website/builder/benchmark-jobs #:make-job-list)
  (:import-from #:ves-website/builder/call-costs #:make-cost-table)
  (:import-from #:ves-website/builder/cases #:make-case)
  (:import-from #:ves-website/builder/cluster #:make-cluster)
  (:import-from #:ves-website/builder/compiler-figures
                #:format-compiler-megabytes #:format-ves-build-time #:make-build-time-bars
                #:make-compiler-size-bars #:make-hello-size-bars)
  (:import-from #:ves-website/builder/exhibits
                #:count-code-bytes #:make-exhibit #:read-report #:show-machine-code
                #:show-mistake #:show-program)
  (:import-from #:ves-website/builder/job-times
                #:find-mean-behind-best #:find-mean-time #:find-mean-time-without
                #:make-time-pairs #:make-time-table)
  (:import-from #:ves-website/builder/library #:count-modules)
  (:import-from #:ves-website/builder/listings #:make-listing #:read-option)
  (:import-from #:ves-website/builder/math-results
                #:count-faster-c #:count-math-functions #:count-missed-angles #:count-right-c
                #:describe-math-time #:make-angle-bars #:make-math-table #:make-math-times
                #:make-math-work #:make-short-math-table #:make-text-sizes #:make-text-table)
  (:import-from #:ves-website/builder/pictures #:credit-picture #:show-film #:show-picture)
  (:import-from #:ves-website/builder/programs #:read-program)
  (:import-from #:ves-website/builder/results #:count-results)
  (:import-from #:ves-website/builder/targets
                #:count-targets #:make-planned-lists #:make-target-table #:spell-target-count)
  (:import-from #:ves-website/builder/tasks #:make-task-list)
  (:import-from #:ves-website/builder/texts #:read-options)
  (:import-from #:ves-website/builder/verdict-table #:count-refused #:make-verdict-table)
  (:import-from #:ves-website/builder/verdicts #:find-verdict #:keep-message)
  (:import-from #:ves-website/builder/work-tables
                #:describe-work-without #:make-since-table #:make-size-table #:make-speed-table)
  (:import-from #:ves-website/builder/works
                #:count-parts #:make-figure #:make-jump-list #:make-part-list)
  (:import-from #:ves-website/builder/works-groups #:read-works-date)
  (:export #:fill-marks))

(in-package #:ves-website/builder/page-marks)

(defun count-all-targets ()
  (format nil "~d" (count-targets)))

;; The first word of a mark, the function that fills it, and words that it always takes. The
;; second word of a mark and the rest of it go along, if the mark has them.
(defparameter *fillers*
  '(("all-targets" make-target-table) ("angle-missed" count-missed-angles)
    ("angle-work" make-angle-bars) ("build-time" make-build-time-bars)
    ("build-ves" format-ves-build-time) ("by" credit-picture) ("case" make-case)
    ("cluster" make-cluster) ("compiler-mb" format-compiler-megabytes)
    ("compiler-size" make-compiler-size-bars) ("count" count-results) ("exhibit" make-exhibit)
    ("film" show-film) ("hello-size" make-hello-size-bars) ("jobs" make-job-list)
    ("library-cost" make-cost-table) ("library-count" count-modules)
    ("machine" show-machine-code) ("machine-bytes" count-code-bytes)
    ("math-c-faster" count-faster-c)
    ("math-c-right" count-right-c) ("math-count" count-math-functions)
    ("math-few" make-short-math-table) ("math-functions" make-math-table)
    ("math-time" make-math-times) ("math-time-said" describe-math-time)
    ("math-work" make-math-work) ("picture" show-picture)
    ("planned-targets" make-planned-lists) ("program-size" make-size-table)
    ("refused-count" count-refused) ("report" read-report) ("shown" show-program)
    ("since" make-since-table) ("slip" show-mistake) ("speed" make-speed-table)
    ("target-count" count-all-targets) ("target-count-six" spell-target-count "six")
    ("tasks" make-task-list) ("text-any" make-text-table "any")
    ("text-short" make-text-table "short") ("text-size" make-text-sizes)
    ("time" make-time-table) ("time-mean" find-mean-time)
    ("time-mean-best" find-mean-behind-best) ("time-mean-without" find-mean-time-without)
    ("time-pairs" make-time-pairs) ("verdicts" make-verdict-table)
    ("work-without" describe-work-without) ("works-count" count-parts)
    ("works-count-gap" count-parts "gap") ("works-count-none" count-parts "none")
    ("works-count-whole" count-parts "whole") ("works-figure" make-figure)
    ("works-jump" make-jump-list) ("works-list" make-part-list)
    ("works-when" read-works-date)))

(defun make-page-listing (language file &optional (words ""))
  "A main page stands alone, so its listings leave out the notes on other listings."
  (let* ((options (read-options words))
         (source (read-program file (read-option "lines" options))))
    (make-listing language source options (keep-message (find-verdict source)))))

(defun fill-mark (mark text)
  "A mark that starts with the name of a language is a listing."
  (declare (ignore mark))
  (destructuring-bind (kind &rest words) (split " " text :limit 3)
    (let ((filler (rest (assoc kind *fillers* :test #'string=))))
      (if filler
          (apply (first filler) (append (rest filler) words))
          (apply #'make-page-listing kind words)))))

(defun fill-marks (text)
  (regex-replace-all "\\{\\{([^}]+)\\}\\}" text #'fill-mark :simple-calls t))
