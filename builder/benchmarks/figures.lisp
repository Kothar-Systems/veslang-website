;;;; The numbers of the site as text, table cells and bars.

(defpackage #:ves-website/builder/benchmarks/figures
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/numbers #:divide #:format-count #:format-fixed)
  (:import-from #:ves-website/builder/html/html #:element)
  (:export #:add-unit #:format-bytes #:format-steps #:format-times #:make-bars
           #:make-figure-cell #:make-figure-row #:make-figure-table))

(in-package #:ves-website/builder/benchmarks/figures)

(defparameter *cycle-platforms* '("uno" "mega"))

(defun format-times (factor)
  (format nil "~a×" (format-fixed factor (if (< factor 10) 1 0))))

(defun add-unit (text unit)
  (format nil "~a ~a" text (element "span" '(:class "unit") unit)))

(defun format-bytes (count)
  "1 KB is 1,000 bytes."
  (cond ((< count 1000) (add-unit (format-count count) "bytes"))
        ((< count 1000000)
         (add-unit (format-fixed (divide count 1000) (if (< count 100000) 1 0)) "KB"))
        (t (add-unit (format-fixed (divide count 1000000) (if (< count 100000000) 1 0)) "MB"))))

(defun format-steps (count &optional (platform ""))
  "A count of instructions, or of cycles on the two Arduinos."
  (add-unit (format-count count)
            (if (member platform *cycle-platforms* :test #'string=) "cycles" "instr.")))

(defun format-measure (value unit)
  (cond ((string= unit "bytes") (format-bytes value))
        ((integerp value) (add-unit (format-count value) unit))
        (t (add-unit (format-fixed value 2) unit))))

(defun make-figure-cell (text &optional is-best)
  (element "td" '(:class "num")
           (if is-best
               (element "span" '(:class "best") text)
               text)))

(defun make-figure-row (name cells)
  (element "tr" nil (element "td" nil name) cells))

(defun make-figure-table (text-heads number-heads rows &optional (css-class "figures"))
  "ROWS holds the HTML of each row."
  (element "div" '(:class "scroll")
           (element "table" (list :class css-class)
                    (element "tr" nil
                             (loop for head in text-heads
                                   collect (element "th" nil head))
                             (loop for head in number-heads
                                   collect (element "th" '(:class "num") head)))
                    rows)))

(defun make-bar (label note text share)
  "SHARE is the length of the bar, from 0 to 1."
  (element "div" (list :class (if (string= label "Ves") "line ves" "line"))
           (element "p" nil label (element "span" nil note))
           (element "div" nil
                    (element "i" (list :style (format nil "--n: ~a" (format-fixed share 4))))
                    (element "b" nil text))))

(defun make-bars (rows unit)
  "Rows of a label, a note and a value. A bar is as long as its value."
  (let ((most (reduce #'max (mapcar #'third rows))))
    (element "div" '(:class "bars")
             (loop for (label note value) in rows
                   collect (make-bar label
                                     note
                                     (format-measure value unit)
                                     (divide value most))))))
