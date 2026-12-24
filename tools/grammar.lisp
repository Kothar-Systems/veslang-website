;;;; Reads every listing of the site by the rules of the grammar page.

(defpackage #:ves-website/tools/grammar
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:count-matches #:regex-replace-all)
  (:import-from #:ves-website/builder/code/tokens #:token-text)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text)
  (:import-from #:ves-website/builder/common/texts
                #:join-lines #:join-texts #:split-lines #:split-words #:trim-line-ends)
  (:import-from #:ves-website/builder/guide/sources #:list-chapter-files #:locate-chapter)
  (:import-from #:ves-website/tools/grammar/parser #:follow-rules)
  (:import-from #:ves-website/tools/grammar/rules #:read-rules)
  (:import-from #:ves-website/tools/grammar/tokens #:read-tokens)
  (:import-from #:ves-website/tools/listings/guide-listings
                #:is-empty #:listing-name #:listing-source #:make-listing #:read-listings
                #:read-stop)
  (:import-from #:ves-website/tools/running/threads #:map-in-parallel)
  (:export #:main))

(in-package #:ves-website/tools/grammar)

(defparameter *threads* 4)
(defparameter *form-error* "V0110")
(defparameter *refused-programs* '("cases/thruster/stop.ves"))
(defparameter *rules* (read-rules (read-text (locate-chapter "grammar"))))

(defun find-programs ()
  (loop for places in '("programs/**/*.ves" "cases/**/*.ves" "bench/**/six.ves")
        append (loop for path in (sort (directory (locate places)) #'string< :key #'namestring)
                     collect (make-listing :name (enough-namestring path (locate))
                                           :options ""
                                           :source (trim-line-ends (read-text path))))))

(defun find-all-listings ()
  (append (remove-if #'is-empty (mapcan #'read-listings (list-chapter-files)))
          (find-programs)))

(defun is-refused (listing)
  "Whether the build stops the listing for its form."
  (or (equal (car (read-stop listing)) *form-error*)
      (member (listing-name listing) *refused-programs* :test #'string=)))

(defun count-open-brackets (line)
  (let ((unquoted (regex-replace-all "\"(?:\\\\.|[^\"\\\\])*\"" line "")))
    (- (count-if (lambda (letter) (find letter "([{")) unquoted)
       (count-if (lambda (letter) (find letter ")]}")) unquoted))))

(defun is-blank (line)
  (null (split-words line)))

(defun split-items (source)
  "The items of a file one by one, so a long file takes no longer than its parts."
  (let ((items '())
        (item-lines '())
        (depth 0)
        (is-doc nil))
    (dolist (line (split-lines source))
      (push line item-lines)

      (when (= (count-matches "\"\"\"" line) 1)
        (setf is-doc (not is-doc)))

      (unless is-doc
        (incf depth (count-open-brackets line)))

      (when (and (is-blank line) (zerop depth) (not is-doc))
        (push (join-lines (reverse item-lines)) items)
        (setf item-lines '())))

    (push (join-lines (reverse item-lines)) items)

    (remove-if #'is-blank (nreverse items))))

(defun quote-tokens (tokens)
  (string-trim '(#\Space #\Newline) (join-texts " " (mapcar #'token-text tokens))))

(defun find-unread-place (item)
  "Where the rules stop reading, or NIL if they read the whole item."
  (let ((tokens (read-tokens item)))
    (multiple-value-bind (count is-whole) (follow-rules *rules* "file" tokens)
      (unless is-whole
        (format nil "read '~a' and then met '~a'"
                (quote-tokens (subseq tokens (max 0 (- count 8)) count))
                (quote-tokens (subseq tokens count (min (length tokens) (+ count 5)))))))))

(defun find-fault (listing)
  (let ((unread-place (some #'find-unread-place (split-items (listing-source listing))))
        (name (listing-name listing)))
    (cond ((and (is-refused listing) (not unread-place))
           (format nil "~a: the rules take a listing that the build refuses" name))
          ((and unread-place (not (is-refused listing)))
           (format nil "~a: ~a" name unread-place)))))

(defun main (words)
  (declare (ignore words))
  (let* ((listings (find-all-listings))
         (faults (remove nil (map-in-parallel *threads* #'find-fault listings))))
    (format t "~{~a~%~}~d listings, ~d that the grammar page does not read~%"
            faults
            (length listings)
            (length faults))

    (null faults)))
