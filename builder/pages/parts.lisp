;;;; The parts of the main pages that the builder makes, such as (case "key") for a famous bug.

(defpackage #:ves-website/builder/pages/parts
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/benchmarks/compiler-figures
                #:format-compiler-megabytes #:format-ves-build-time #:make-build-time-bars
                #:make-compiler-size-bars #:make-hello-size-bars)
  (:import-from #:ves-website/builder/benchmarks/job-times
                #:find-mean-behind-best #:find-mean-time #:find-mean-time-without
                #:make-time-pairs #:make-time-table)
  (:import-from #:ves-website/builder/benchmarks/jobs #:make-job-list)
  (:import-from #:ves-website/builder/benchmarks/math-results
                #:count-faster-c #:count-math-functions #:count-missed-angles #:count-right-c
                #:describe-math-time #:make-angle-bars #:make-math-table #:make-math-times
                #:make-math-work #:make-short-math-table #:make-text-sizes #:make-text-table)
  (:import-from #:ves-website/builder/benchmarks/results #:count-results)
  (:import-from #:ves-website/builder/benchmarks/work-tables
                #:describe-fixed-part #:describe-job-code #:describe-work-without
                #:make-since-table #:make-size-table #:make-speed-table)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/library/call-costs #:make-cost-table)
  (:import-from #:ves-website/builder/library/directory #:count-modules)
  (:import-from #:ves-website/builder/library/tasks #:make-task-list)
  (:import-from #:ves-website/builder/listings/cases #:make-case)
  (:import-from #:ves-website/builder/listings/exhibits
                #:count-code-bytes #:make-exhibit #:read-report #:show-machine-code #:show-mistake
                #:show-program)
  (:import-from #:ves-website/builder/listings/listings #:make-listing #:read-option)
  (:import-from #:ves-website/builder/listings/programs #:read-program)
  (:import-from #:ves-website/builder/listings/verdict-table #:count-refused #:make-verdict-table)
  (:import-from #:ves-website/builder/listings/verdicts #:find-verdict #:keep-message)
  (:import-from #:ves-website/builder/pages/cluster #:make-cluster)
  (:import-from #:ves-website/builder/pages/pictures
                #:credit-picture #:show-film #:show-globe #:show-picture)
  (:import-from #:ves-website/builder/pages/sign-up #:make-sign-up-button)
  (:import-from #:ves-website/builder/pages/targets
                #:make-coming-table #:make-planned-lists #:make-today-table #:spell-today-count)
  (:import-from #:ves-website/builder/pages/works
                #:count-parts #:make-figure #:make-jump-list #:make-part-list)
  (:import-from #:ves-website/builder/pages/works-groups #:read-works-date)
  (:import-from #:ves-website/builder/version #:name-version)
  (:export #:make-part #:read-page))

(in-package #:ves-website/builder/pages/parts)

;; The name of a part, the function that makes it, and words that it always takes. The words
;; behind the name go along.
(defparameter *makers*
  '(("angle-missed" count-missed-angles)
    ("angle-work" make-angle-bars) ("build-time" make-build-time-bars)
    ("build-ves" format-ves-build-time) ("by" credit-picture) ("case" make-case)
    ("cluster" make-cluster) ("coming-targets" make-coming-table)
    ("compiler-mb" format-compiler-megabytes)
    ("compiler-size" make-compiler-size-bars) ("count" count-results) ("exhibit" make-exhibit)
    ("film" show-film) ("fixed-part" describe-fixed-part) ("globe" show-globe)
    ("hello-size" make-hello-size-bars) ("job-code" describe-job-code) ("jobs" make-job-list)
    ("library-cost" make-cost-table) ("library-count" count-modules)
    ("machine" show-machine-code) ("machine-bytes" count-code-bytes)
    ("math-c-faster" count-faster-c)
    ("math-c-right" count-right-c) ("math-count" count-math-functions)
    ("math-few" make-short-math-table) ("math-functions" make-math-table)
    ("math-time" make-math-times) ("math-time-said" describe-math-time)
    ("math-work" make-math-work) ("picture" show-picture)
    ("planned-targets" make-planned-lists) ("program-size" make-size-table)
    ("refused-count" count-refused) ("report" read-report) ("shown" show-program)
    ("sign-up" make-sign-up-button) ("since" make-since-table) ("slip" show-mistake)
    ("speed" make-speed-table)
    ("tasks" make-task-list) ("text-any" make-text-table "any")
    ("text-short" make-text-table "short") ("text-size" make-text-sizes)
    ("time" make-time-table) ("time-mean" find-mean-time)
    ("time-mean-best" find-mean-behind-best) ("time-mean-without" find-mean-time-without)
    ("time-pairs" make-time-pairs) ("today-count" spell-today-count)
    ("today-targets" make-today-table) ("verdicts" make-verdict-table)
    ("version" name-version)
    ("work-without" describe-work-without) ("works-count" count-parts)
    ("works-count-gap" count-parts "gap") ("works-count-none" count-parts "none")
    ("works-count-whole" count-parts "whole") ("works-figure" make-figure)
    ("works-jump" make-jump-list) ("works-list" make-part-list)
    ("works-when" read-works-date)))

(defparameter *languages* '("ves" "c" "cpp" "asm"))

(defun name-options (settings)
  "Pairs of a name and a value."
  (loop for (name value) on settings by #'cddr
        collect (cons (string-downcase name) value)))

(defun make-page-listing (language file &rest settings)
  "A main page stands alone, so its listings leave out the notes on other listings."
  (let* ((options (name-options settings))
         (source (read-program file (read-option "lines" options))))
    (make-listing language source options (keep-message (find-verdict source)))))

(defun make-part (form)
  "Gives the HTML. A list that starts with the name of a language is a listing."
  (destructuring-bind (name &rest words) form
    (let* ((kind (string-downcase name))
           (maker (rest (assoc kind *makers* :test #'string=))))
      (cond (maker (apply (first maker) (append (rest maker) words)))
            ((member kind *languages* :test #'string=) (apply #'make-page-listing kind words))
            (t (error "nothing makes the part ~a" kind))))))

(defun read-page (name)
  "The lists of a page, whose names of parts are symbols of this package."
  (let ((*package* (find-package '#:ves-website/builder/pages/parts)))
    (uiop:read-file-forms (locate "pages/" name ".lisp") :external-format :utf-8)))
