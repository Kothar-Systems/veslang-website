;;;; Compares each listing and grammar rule with the documents of the compiler that the words
;;;; name. Without documents it checks only the form of each listing.

(defpackage #:ves-website/tools/check
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:read-text)
  (:import-from #:ves-website/builder/common/json #:field)
  (:import-from #:ves-website/builder/common/matches #:find-matches #:found-groups)
  (:import-from #:ves-website/builder/common/texts #:holds #:join-lines #:split-lines)
  (:import-from #:ves-website/builder/guide/sources #:list-chapter-files)
  (:import-from #:ves-website/tools/grammar/reference #:find-grammar-faults)
  (:import-from #:ves-website/tools/listings/form #:find-form-faults #:is-error-code)
  (:import-from #:ves-website/tools/listings/guide-listings
                #:is-empty #:listing-name #:listing-source #:read-listings #:read-stop)
  (:import-from #:ves-website/tools/listings/page-programs #:find-page-programs)
  (:export #:main))

(in-package #:ves-website/tools/check)

(defun find-guide-listings ()
  (remove-if #'is-empty (mapcan #'read-listings (list-chapter-files))))

(defun read-cases (docs)
  "The programs of the documents, each with the sentence behind it that says what happens."
  (let ((cases (make-hash-table :test #'equal)))
    (dolist (match (find-matches "(?s)```\\n(.*?)\\n```\\n\\n([^\\n]*)" docs))
      (destructuring-bind (source sentence) (found-groups match)
        (setf (gethash source cases) (uiop:strcat (field cases source "") sentence))))

    cases))

(defun is-refused (listing sentence)
  (and (not (read-stop listing))
       (holds "stops with" sentence)
       (not (holds "It builds" sentence))))

(defun print-stop (listing sentence)
  (destructuring-bind (code . line) (read-stop listing)
    (let ((is-same (holds (format nil "stops with ~a at line ~d" code line) sentence)))
      (format t "~a: ~a ~:[BUT ~a~;agrees~]~%" (listing-name listing) code is-same sentence))))

(defun print-verdict (listing sentence)
  "Prints how a listing stands to what the documents say of the same program."
  (let ((name (listing-name listing))
        (stop (read-stop listing)))
    (cond ((and stop (string/= sentence "")) (print-stop listing sentence))
          (stop (format t "~a: ~a is not a test of its own~%" name (car stop)))
          ((is-refused listing sentence)
           (format t "~a: the documents refuse this listing: ~a~%" name sentence)))))

(defun trim-lines (text)
  (mapcar (lambda (line) (string-trim " " line)) (split-lines text)))

(defun print-own-lines (listing known-lines)
  (let ((own-lines (loop for line in (trim-lines (listing-source listing))
                         unless (or (string= line "") (field known-lines line))
                           collect line)))
    (when own-lines
      (let ((first-line (first own-lines)))
        (format t "~a: ~d lines of its own, first '~a'~%"
                (listing-name listing)
                (length own-lines)
                (subseq first-line 0 (min 70 (length first-line))))))))

(defun index-lines (docs)
  (let ((lines (make-hash-table :test #'equal)))
    (dolist (line (trim-lines docs))
      (setf (gethash line lines) t))

    lines))

(defun print-comparison (listings cases docs)
  (let ((known-lines (index-lines docs)))
    (dolist (listing listings)
      (print-verdict listing (field cases (listing-source listing) ""))
      (print-own-lines listing known-lines))))

(defun find-listing-faults (listing cases)
  (let ((faults (append (find-form-faults listing)
                        (when (is-refused listing (field cases (listing-source listing) ""))
                          '("refused by the documents")))))
    (loop for fault in faults
          collect (format nil "~a: ~a" (listing-name listing) fault))))

(defun list-documented-codes (docs)
  (let ((codes (loop for match in (find-matches "(?m)^- (V\\d{4}) " docs)
                     collect (first (found-groups match)))))
    (sort (remove-duplicates codes :test #'string=) #'string<)))

(defun find-page-faults (docs)
  "What the pages of error codes and of the grammar lack beside the documents."
  (append (loop for code in (remove-if #'is-error-code (list-documented-codes docs))
                collect (format nil "errors.txt: ~a is missing" code))
          (loop for fault in (find-grammar-faults docs)
                collect (format nil "grammar.md: ~a" fault))))

(defun main (words)
  (let* ((docs (join-lines (mapcar #'read-text words)))
         (cases (read-cases docs))
         (listings (append (find-guide-listings) (find-page-programs)))
         (faults (append (loop for listing in listings
                               append (find-listing-faults listing cases))
                         (and words (find-page-faults docs)))))
    (when words
      (print-comparison listings cases docs))

    (format t "~{~a~%~}~d listings, ~d faults~%" faults (length listings) (length faults))

    (null faults)))
