;;;; What the build says to each listing, as tools/today found it.

(defpackage #:ves-website/builder/listings/verdicts
  (:use #:common-lisp)
  (:import-from #:sha1 #:sha1-hex)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/json #:field #:list-values #:read-json)
  (:import-from #:ves-website/builder/common/texts #:trim-line-ends)
  (:export #:count-verdicts #:find-verdict #:keep-message #:make-listing-key))

(in-package #:ves-website/builder/listings/verdicts)

(defparameter *verdicts* (read-json (locate "data/today.json")))
(defparameter *key-length* 12)

(defun make-listing-key (source)
  (let ((bytes (sb-ext:string-to-octets (trim-line-ends source) :external-format :utf-8)))
    (subseq (string-downcase (sha1-hex bytes)) 0 *key-length*)))

(defun find-verdict (source)
  "Gives an empty verdict for a listing that tools/today has not built yet."
  (field *verdicts* (make-listing-key source) (make-hash-table :test #'equal)))

(defun keep-message (verdict)
  "The verdict of a listing that stands alone, without the notes on others."
  (let ((message (make-hash-table :test #'equal)))
    (setf (gethash "says" message) (field verdict "says"))

    message))

(defun count-verdicts (kind)
  (count kind (list-values *verdicts*)
         :key (lambda (verdict) (field verdict "verdict"))
         :test #'string=))
