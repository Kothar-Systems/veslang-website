;;;; The exhibit of three boards that share work.

(defpackage #:ves-website/builder/pages/cluster
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/benchmarks/results #:read-rows)
  (:import-from #:ves-website/builder/common/json #:field)
  (:import-from #:ves-website/builder/html/html #:element)
  (:export #:make-cluster))

(in-package #:ves-website/builder/pages/cluster)

;; Each change holds a time in ms, a duty and the boards that have it from then on, one bit each.
(defparameter *cluster* (read-rows "cluster.json"))
(defparameter *duties* '(("drives the motor" . 30) ("runs the camera" . 50) ("draws the map" . 40)))
(defparameter *boards* '(0 1 2))
(defparameter *all-boards* #b111)
(defparameter *switch-time* 3000)

(defun find-loss (board)
  "The changes when a board goes off while all three are on."
  (field (find-if (lambda (row)
                    (and (= (field row "before") *all-boards*)
                         (= (field row "board") board)))
                  *cluster*)
         "changes"))

(defun has-duty (board duty)
  "Whether the board has a duty while all three are on. The first changes name the owners."
  (loop for (nil changed-duty boards) in (find-loss board)
        repeat (length *duties*)
        when (= changed-duty duty)
          return (logbitp board boards)))

(defun make-duty (duty board)
  (destructuring-bind (name . load) (nth duty *duties*)
    (element "li"
             (list :class (if (has-duty board duty) "on" "")
                   :style (format nil "--load:~d" load))
             (element "b" nil name)
             (element "span" nil (format nil "~d %" load))
             (and (/= duty board)
                  (element "i" nil (format nil "for board ~d" duty))))))

(defun add-loads (board)
  (loop for (nil . load) in *duties*
        for duty from 0
        when (has-duty board duty)
          sum load))

(defun make-board (board)
  (element "div" '(:class "board")
           (element "p" '(:class "name")
                    (format nil "Board ~d" board)
                    (element "span" '(:class "load")
                             (format nil "busy ~d % of the time" (add-loads board))))
           (element "ul" '(:class "duties")
                    (loop for nil in *duties*
                          for duty from 0
                          collect (make-duty duty board)))
           (element "button" '(:class "button" :type "button" :hidden t)
                    (format nil "Switch board ~d off" board))))

(defun make-loss-row (board)
  (destructuring-bind (time duty boards) (first (last (find-loss board)))
    (element "tr" nil
             (element "td" nil (format nil "Board ~d goes off" board))
             (element "td" nil
                      (format nil "Board ~d ~a"
                              (1- (integer-length boards))
                              (car (nth duty *duties*))))
             (element "td" nil (format nil "after ~d ms" (- time *switch-time*))))))

(defun write-loss (row)
  (format nil "{\"before\":~d,\"board\":~d,\"changes\":[~{[~{~d~^,~}]~^,~}]}"
          (field row "before")
          (field row "board")
          (field row "changes")))

(defun make-cluster ()
  "The page's script plays the record of each loss and return, which goes along as JSON."
  (element "div" '(:class "cluster")
           (element "p" '(:class "scale")
                    (element "span" nil "0 %")
                    (element "span" nil "all of its time, 100 %"))
           (mapcar #'make-board *boards*)
           (element "ol" '(:class "news" :aria-live "polite")
                    (element "li" nil "All three boards are on, and each does its own job."))
           (element "table" '(:class "rows same") (mapcar #'make-loss-row *boards*))
           (element "script" '(:type "application/json")
                    (format nil "[~{~a~^,~}]" (mapcar #'write-loss *cluster*)))))
