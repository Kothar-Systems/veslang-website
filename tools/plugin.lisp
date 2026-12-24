;;;; Compares the plugin of the guide with the copy in the repository of the editor. The word is the
;;;; path of that copy, a page in Markdown with the same three files.

(defpackage #:ves-website/tools/plugin
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text)
  (:import-from #:ves-website/builder/common/matches #:find-matches #:found-groups)
  (:export #:main))

(in-package #:ves-website/tools/plugin)

(defparameter *code-block* "(?s)```[a-z]+\\n(.*?\\n)```")

(defun list-code-blocks (text)
  (loop for match in (find-matches *code-block* text)
        collect (first (found-groups match))))

(defun list-guide-files ()
  "The code of the page, and the file that it offers beside it."
  (cons (read-text (locate "web/plugins/line_count/json.lisp"))
        (list-code-blocks (read-text (locate "chapters/editor/editor-write-plugin.md")))))

(defun name-block (block)
  "The first line, which tells the files apart."
  (subseq block 0 (position #\Newline block)))

(defun main (words)
  (let* ((guide-files (list-guide-files))
         (copied-files (list-code-blocks (read-text (first words))))
         (strange-files (set-difference copied-files guide-files :test #'string=)))
    (format t "~d files, ~d that differ~%" (length copied-files) (length strange-files))
    (format t "~{    ~a~%~}" (mapcar #'name-block strange-files))

    (and (= (length copied-files) 3) (null strange-files))))
