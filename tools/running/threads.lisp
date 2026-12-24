;;;; Shares work between threads.

(defpackage #:ves-website/tools/running/threads
  (:use #:common-lisp)
  (:import-from #:lparallel #:*kernel* #:end-kernel #:make-kernel #:pmapcar)
  (:export #:map-in-parallel))

(in-package #:ves-website/tools/running/threads)

(defun map-in-parallel (thread-count work items)
  "The results in the order of the items. A thread takes the next item once it has none."
  (let ((*kernel* (make-kernel thread-count)))
    (unwind-protect (pmapcar work :parts (max 1 (length items)) items)
      (end-kernel :wait t))))
