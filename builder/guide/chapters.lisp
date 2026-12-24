;;;; The chapters of the guide, read from their Markdown.

(defpackage #:ves-website/builder/guide/chapters
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all)
  (:import-from #:ves-website/builder/common/files #:locate #:read-lines #:read-text)
  (:import-from #:ves-website/builder/common/matches #:find-matches #:found-end #:found-groups)
  (:import-from #:ves-website/builder/common/texts #:holds #:replace-text #:split-words)
  (:import-from #:ves-website/builder/guide/chapter #:make-chapter)
  (:import-from #:ves-website/builder/guide/fences #:put-figures #:take-fences)
  (:import-from #:ves-website/builder/guide/markdown #:render-markdown)
  (:import-from #:ves-website/builder/guide/sources #:locate-chapter)
  (:import-from #:ves-website/builder/html/html #:element #:make-anchor #:strip-tags)
  (:import-from #:ves-website/builder/library/call-chapters #:make-call-chapters)
  (:import-from #:ves-website/builder/library/directory #:make-directory)
  (:import-from #:ves-website/builder/listings/error-codes #:make-error-tables)
  (:import-from #:ves-website/builder/listings/verdicts #:count-verdicts)
  (:import-from #:ves-website/builder/version #:name-version)
  (:export #:read-contents))

(in-package #:ves-website/builder/guide/chapters)

(defparameter *opening* "^# (.*)\\n> (.*)\\n")
(defparameter *section-heading* "<h2>(.*?)</h2>")

(defparameter *index-table*
  (uiop:strcat "(?s)<table>(?=\\s*<thead>\\s*<tr>(?:(?!</tr>).)*"
               "<th>(?:Chapter|Example)</th>\\s*</tr>)"))

(defun fill-counts (text)
  (let ((builds (format nil "~d" (count-verdicts "builds")))
        (stops (format nil "~d" (count-verdicts "stops"))))
    (replace-text (replace-text text "TODAY_BUILDS" builds) "TODAY_STOPS" stops)))

(defun fill-version (text)
  (replace-text text "TODAY_VERSION" (name-version)))

(defun dress-tables (body)
  "Lets wide tables scroll, and marks the tables that list chapters or examples."
  (let* ((opened (replace-text body "<table>" "<div class=\"scroll\"><table>"))
         (closed (replace-text opened "</table>" "</table></div>")))
    (regex-replace-all *index-table* closed "<table class=\"index\">")))

(defun list-sections (body)
  "Pairs of the anchor and the title of each heading."
  (loop for heading in (find-matches *section-heading* body)
        for (title) = (found-groups heading)
        collect (cons (make-anchor title) (strip-tags title))))

(defun anchor-heading (heading title)
  (declare (ignore heading))
  (let ((anchor (make-anchor title)))
    (element "h2" (list :id anchor)
             (element "a" (list :href (uiop:strcat "#" anchor)) title))))

(defun put-part (body mark make-part)
  "Puts what the function makes in the place of a mark, if the chapter has it."
  (let ((paragraph (element "p" nil mark)))
    (if (holds paragraph body)
        (replace-text body paragraph (funcall make-part))
        body)))

(defun render-chapter (text)
  (multiple-value-bind (plain-text figures) (take-fences (fill-version (fill-counts text)))
    (let ((body (put-figures (dress-tables (render-markdown plain-text)) figures)))
      (put-part (put-part body "@@errors@@" #'make-error-tables)
                "@@library@@"
                #'make-directory))))

(defun read-chapter (name)
  (let* ((text (read-text (locate-chapter name)))
         (opening (first (find-matches *opening* text)))
         (body (render-chapter (subseq text (found-end opening)))))
    (destructuring-bind (title about) (found-groups opening)
      (make-chapter :name name
                    :title title
                    :about about
                    :body (regex-replace-all *section-heading* body #'anchor-heading
                                             :simple-calls t)
                    :sections (list-sections body)))))

(defun read-contents ()
  "Pairs of the title of a group and its chapters.
contents.txt has the title of a group on one line and its chapters on the next."
  (loop for (title names) on (read-lines (locate "chapters/contents.txt")) by #'cddr
        collect (cons title (mapcar #'read-chapter (split-words names)))
        when (string= title "Standard library")
          collect (cons "Every call" (make-call-chapters))))
