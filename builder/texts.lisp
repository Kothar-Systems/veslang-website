;;;; Small steps on text that many parts need.

(defpackage #:ves-website/builder/texts
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:quote-meta-chars #:regex-replace-all)
  (:export #:cut-end #:cut-start #:ends-with #:fill-template #:holds #:join-lines #:join-texts
           #:make-slug #:make-title-case #:read-numbers #:read-options #:replace-text
           #:split-at-first #:split-lines #:split-words #:starts-with #:trim-line-ends))

(in-package #:ves-website/builder/texts)

(defparameter *spaces*
  (list #\Space #\Tab #\Newline #\Return #\Page (code-char 11) (code-char 160)))

(defun starts-with (start text)
  (uiop:string-prefix-p start text))

(defun ends-with (end text)
  (uiop:string-suffix-p text end))

(defun holds (part text)
  (and (search part text) t))

(defun cut-start (start text)
  "The text without this start, or the whole text if it starts in another way."
  (if (starts-with start text)
      (subseq text (length start))
      text))

(defun cut-end (end text)
  (if (ends-with end text)
      (subseq text 0 (- (length text) (length end)))
      text))

(defun trim-line-ends (text)
  (string-right-trim '(#\Newline) text))

(defun join-texts (separator texts)
  (with-output-to-string (joined)
    (loop for (text . others) on texts
          do (write-string text joined)
          when others
            do (write-string separator joined))))

(defun join-lines (lines)
  (join-texts (string #\Newline) lines))

(defun split-lines (text)
  (uiop:split-string text :separator '(#\Newline)))

(defun split-words (text)
  (remove "" (uiop:split-string text :separator *spaces*) :test #'string=))

(defun split-at-first (separator text)
  "The text before the first separator and the text behind it, which is empty without one."
  (let ((place (search separator text)))
    (if place
        (values (subseq text 0 place) (subseq text (+ place (length separator))))
        (values text ""))))

(defun replace-text (text old new)
  (regex-replace-all (quote-meta-chars old) text (list new)))

(defun make-title-case (text)
  "The text with a capital as its first letter."
  (if (string= text "")
      text
      (uiop:strcat (string-upcase (subseq text 0 1)) (subseq text 1))))

(defun make-slug (text)
  "The words of a title, in small letters and with a hyphen between them. It takes no HTML."
  (string-trim "-" (regex-replace-all "[^a-z0-9]+" (string-downcase text) "-")))

(defun read-span (text)
  (multiple-value-bind (first-number last-number) (split-at-first "-" text)
    (loop for i from (parse-integer first-number)
            to (parse-integer (if (string= last-number "") first-number last-number))
          collect i)))

(defun read-numbers (text)
  "Reads numbers and ranges, such as 1,4-6."
  (and text (mapcan #'read-span (uiop:split-string text :separator ","))))

(defun read-options (text)
  "Pairs of a name and a value for each word such as mark=4."
  (loop for word in (split-words text)
        when (find #\= word)
          collect (multiple-value-call #'cons (split-at-first "=" word))))

(defun fill-template (template values)
  "Puts the values in the place of their names, which stand in braces. VALUES is a property list."
  (regex-replace-all
   "\\{([a-z_]+)\\}"
   template
   (lambda (mark name)
     (declare (ignore mark))
     (or (getf values (intern (string-upcase (substitute #\- #\_ name)) :keyword))
         (error "the template asks for ~a, and nothing has that name" name)))
   :simple-calls t))
