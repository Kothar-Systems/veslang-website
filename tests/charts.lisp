;;;; Tests that each bar of a chart is as long as the number beside it.

(defpackage #:ves-website/tests/charts
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser/browser-forms #:select #:select-all)
  (:import-from #:ves-website/tests/browser/page #:*desktop* #:*phone* #:check-pages)
  (:import-from #:ves-website/tests/browser/site-pages #:*main-pages* #:*result-pages*)
  (:export #:*tests*))

(in-package #:ves-website/tests/charts)

;; The numbers are rounded, and the smallest bar keeps a width that a reader can see.
(defparameter *find-wrong-bars*
  '((var most-difference 0.04)
    (var sizes (create "bytes" 1 "KB" 1000 "MB" 1000000))

    (defun read-value (line)
      (let ((text (chain (select "b" line) text-content (replace (regex "/,/g") "")))
            (unit (@ (select ".unit" line) text-content)))
        (* (parse-float text) (or (getprop sizes unit) 1))))

    (defun measure-bar (line)
      (create name (@ (select "p" line) text-content)
              value (read-value line)
              width (@ (find-box (select "i" line)) width)))

    (defun find-most (bars key)
      (chain bars (reduce (lambda (most bar) (max most (getprop bar key))) 0)))

    (defun list-wrong-bars (chart)
      (let* ((bars (chain (select-all ".line" chart) (map measure-bar)))
             (most-value (find-most bars "value"))
             (most-width (find-most bars "width")))
        (chain bars
               (filter (lambda (bar)
                         (> (abs (- (/ (@ bar value) most-value) (/ (@ bar width) most-width)))
                            most-difference)))
               (map (lambda (bar)
                      (+ (@ bar name) " is " (chain (/ (@ bar value) most-value) (to-fixed 2))
                         " of the largest, and its bar is "
                         (chain (/ (@ bar width) most-width) (to-fixed 2))))))))

    (chain (select-all ".bars")
           (filter (lambda (chart) (> (@ chart offset-width) 0)))
           (flat-map list-wrong-bars))))

(defun check-bars (site)
  (check-pages site
               (append *main-pages* *result-pages*)
               (list *phone* *desktop*)
               *find-wrong-bars*))

(defparameter *tests* '(("a bar is as long as its number" . check-bars)))
