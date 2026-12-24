;;;; Turns the Markdown of the guide into HTML. It knows headings, paragraphs, lists, tables,
;;;; code and links, and leaves every other mark as it stands.

(defpackage #:ves-website/builder/guide/markdown
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all #:scan #:split)
  (:import-from #:ves-website/builder/common/texts
                #:cut-start #:join-lines #:replace-text #:split-lines #:starts-with)
  (:import-from #:ves-website/builder/html/html #:element #:escape-text)
  (:export #:render-markdown))

(in-package #:ves-website/builder/guide/markdown)

(defparameter *spaces* '(#\Space #\Newline))

;; Letters that no chapter holds. One stands around the number of a code, one for a bar.
(defparameter *code-mark* (code-char 0))
(defparameter *bar-mark* (code-char 1))

(defparameter *held-code* (format nil "~c(\\d+)~:*~c" *code-mark*))

(defun make-link (link words address)
  (declare (ignore link))
  (element "a" (list :href address) words))

(defun render-links (text)
  (regex-replace-all "\\[([^\\]]*)\\]\\(([^)]*)\\)" text #'make-link :simple-calls t))

(defun render-code (piece)
  (element "code" nil (escape-text (string-trim " `" piece))))

(defun hold-codes (text)
  "Gives the text with a number for each code, and the HTML of the codes."
  (let* ((codes '())
         (held-text (regex-replace-all "`[^`]+`"
                                       text
                                       (lambda (piece)
                                         (push (render-code piece) codes)
                                         (format nil "~c~d~2:*~c"
                                                 *code-mark*
                                                 (1- (length codes))))
                                       :simple-calls t)))
    (values held-text (nreverse codes))))

(defun put-codes (text codes)
  (regex-replace-all *held-code*
                     text
                     (lambda (place number)
                       (declare (ignore place))
                       (nth (parse-integer number) codes))
                     :simple-calls t))

(defun render-inline (text)
  "Code goes first, since no mark inside of it counts."
  (multiple-value-bind (held-text codes) (hold-codes text)
    (put-codes (render-links (escape-text held-text)) codes)))

(defun render-heading (line)
  (element "h2" nil (render-inline (cut-start "## " line))))

(defun render-list (tag marker block)
  "An item may go on in the lines below it."
  (element tag nil
           (string #\Newline)
           (loop for item in (rest (split marker block))
                 collect (element "li" nil (render-inline (string-trim *spaces* item)))
                 collect (string #\Newline))))

(defun hide-bars (row)
  "A bar inside code, or one behind a backslash, ends no cell."
  (regex-replace-all "\\\\\\||`[^`]*`"
                     row
                     (lambda (piece) (substitute *bar-mark* #\| piece))
                     :simple-calls t))

(defun split-row (row)
  (loop for cell in (split "\\|" (string-trim "|" (hide-bars row)))
        for text = (string-trim " " (substitute #\| *bar-mark* cell))
        collect (replace-text text "\\|" "|")))

(defun render-row (tag row)
  (element "tr" nil
           (string #\Newline)
           (loop for cell in (split-row row)
                 collect (element tag nil (render-inline cell))
                 collect (string #\Newline))))

(defun render-table (lines)
  (destructuring-bind (head rule &rest rows) lines
    (declare (ignore rule))
    (join-lines (append '("<table>" "<thead>")
                        (list (render-row "th" head))
                        '("</thead>" "<tbody>")
                        (mapcar (lambda (row) (render-row "td" row)) rows)
                        '("</tbody>" "</table>")))))

(defun render-block (block)
  (cond ((starts-with "## " block) (render-heading block))
        ((starts-with "|" block) (render-table (split-lines block)))
        ((starts-with "- " block) (render-list "ul" "(?m)^- " block))
        ((scan "^\\d+\\. " block) (render-list "ol" "(?m)^\\d+\\. " block))
        (t (element "p" nil (render-inline block)))))

(defun list-blocks (text)
  (remove "" (split "\\n\\s*\\n" (string-trim *spaces* text)) :test #'string=))

(defun render-markdown (text)
  (join-lines (mapcar #'render-block (list-blocks text))))
