;;;; Reads the modules and their calls from the library documents of the compiler.

(defpackage #:ves-website/tools/library/documents
  (:use #:common-lisp)
  (:import-from #:cl-ppcre
                #:all-matches-as-strings #:regex-replace-all #:register-groups-bind #:scan
                #:split)
  (:import-from #:ves-website/builder/common/files #:read-text)
  (:import-from #:ves-website/builder/common/json #:field #:make-object)
  (:import-from #:ves-website/builder/common/matches #:found-groups #:split-at-matches)
  (:import-from #:ves-website/builder/common/texts #:split-at-first #:trim-line-ends)
  (:import-from #:ves-website/tools/library/examples #:make-program)
  (:export #:read-document))

(in-package #:ves-website/tools/library/documents)

(defparameter *spaces* '(#\Space #\Newline))

(defun join-paragraph (text)
  (regex-replace-all "\\s*\\n\\s*" (string-trim *spaces* text) " "))

(defun read-dash-entry (item)
  "The signature stands in code, between as many marks as it needs, and the rest behind a colon."
  (register-groups-bind (nil signature words)
      ("(?s)^- (`+)(.*?)\\1(?:: (.*))?$" (join-paragraph item))
    (list (string-trim " " signature) (or words ""))))

(defun read-dash-entries (body)
  (remove nil (mapcar #'read-dash-entry
                      (all-matches-as-strings "(?sm)^- `.*?(?=\\n- |\\n\\n|\\z)" body))))

(defun read-block-entries (body)
  "Entries written as a block of code with a paragraph below it."
  (multiple-value-bind (paragraphs blocks) (split-at-matches "(?sm)^```\\n(.*?)^```\\n" body)
    (loop for block in blocks
          for words in (rest paragraphs)
          collect (list (trim-line-ends (first (found-groups block)))
                        (join-paragraph words)))))

(defun read-example (name body)
  "The program from the block of code above the first entry with a dash, or NIL."
  (register-groups-bind (code) ("(?s)\\A(?:(?!\\n- `).)*?\\n```\\n(.*?\\n)```\\n.*\\n- `" body)
    (make-program name code)))

(defun add-example (module body)
  (let ((example (read-example (field module "name") body)))
    (when example
      (setf (gethash "example" module) example)))

  module)

(defun read-module (section)
  (multiple-value-bind (name rest) (split-at-first (string #\Newline) section)
    (let ((body (or (first (split "(?m)^#+ " rest)) "")))
      (add-example
       (make-object "name" name
                    "about" (join-paragraph (or (first (split "(?m)^(?:- `|```)" body)) ""))
                    "entries" (if (scan "(?m)^- `" body)
                                  (read-dash-entries body)
                                  (read-block-entries body)))
       body))))

(defun read-modules (text head)
  "The modules under the headings of this level that have an entry."
  (loop for section in (rest (split (format nil "(?m)^~a " head) text))
        for module = (read-module section)
        when (field module "entries")
          collect module))

(defun add-chip (title module)
  "The module with its chip, if the chapter is about one."
  (register-groups-bind (chip) ("^The ((?:STM32|RP)\\w+)$" title)
    (setf (gethash "chip" module) chip))

  module)

(defun read-chapter-modules (title chapters)
  (let ((chapter (or (cdr (assoc title chapters :test #'string=))
                     (error "the library document has no chapter ~a" title))))
    (mapcar (lambda (module) (add-chip title module))
            (read-modules chapter "###"))))

(defun split-chapters (text)
  "Pairs of a title and the text of its chapter."
  (loop for section in (rest (split "(?m)^## " text))
        collect (multiple-value-call #'cons (split-at-first (string #\Newline) section))))

(defun read-document (path titles head)
  "The modules below the chapters with these titles, or all under HEAD if there are none."
  (let ((text (read-text path)))
    (if titles
        (loop with chapters = (split-chapters text)
              for title in titles
              append (read-chapter-modules title chapters))
        (read-modules text head))))
