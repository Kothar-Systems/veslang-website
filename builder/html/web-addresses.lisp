;;;; The addresses of the files in web/.

(defpackage #:ves-website/builder/html/web-addresses
  (:use #:common-lisp)
  (:import-from #:sha1 #:sha1-hex)
  (:import-from #:ves-website/builder/common/files #:locate #:read-bytes)
  (:export #:stamp-file))

(in-package #:ves-website/builder/html/web-addresses)

(defun stamp-file (name)
  "The address ends in a mark of the content, so no browser pairs a page with an older copy."
  (let ((digest (sha1-hex (read-bytes (locate "web/" name)))))
    (format nil "web/~a?v=~(~a~)" name (subseq digest 0 8))))
