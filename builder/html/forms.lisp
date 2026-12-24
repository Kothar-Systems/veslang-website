;;;; Writes HTML from Lisp lists, such as (:p :class "say" "Read " (:a :href "#more" "more")).

(defpackage #:ves-website/builder/html/forms
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all)
  (:import-from #:ves-website/builder/common/texts #:join-texts)
  (:import-from #:ves-website/builder/html/html
                #:element #:escape-quoted #:escape-text #:open-tag)
  (:export #:render #:render-all))

(in-package #:ves-website/builder/html/forms)

(defparameter *single-elements* '(:br :img :input :link :meta))

;; Each of these ends its line in the page.
(defparameter *blocks*
  '(:aside :body :dd :details :dialog :div :dl :dt :footer :h1 :h2 :h3 :head :header :html :li
    :link :main :meta :nav :ol :p :script :section :table :tbody :thead :title :tr :ul))

(defun split-attributes (words)
  "The attributes in front, and the contents behind them as a second value."
  (let ((attributes (loop while (keywordp (first words))
                          collect (pop words)
                          collect (pop words))))
    (values attributes words)))

(defun escape-value (value)
  (if (stringp value) (escape-quoted value) value))

(defun escape-attributes (attributes)
  (loop for (name value) on attributes by #'cddr
        collect name
        collect (escape-value value)))

(defun render-element (name words make-part)
  "The links of a :nav stand on lines of their own, so their words never run together."
  (multiple-value-bind (attributes contents) (split-attributes words)
    (let ((tag (string-downcase name))
          (values-in-tag (escape-attributes attributes)))
      (if (member name *single-elements*)
          (apply #'open-tag tag values-in-tag)
          (element tag values-in-tag
                   (join-texts (if (eq name :nav) (string #\Newline) "")
                               (render-each contents make-part)))))))

(defun render (form &optional make-part)
  "Text gets escaped, and (:raw text) is HTML already. MAKE-PART gives the HTML of a list that
starts with a name of another kind, such as (case \"chip\")."
  (cond ((null form) "")

        ((stringp form)
         (escape-text (regex-replace-all "\\s+" form " ")))

        ((eq (first form) :raw)
         (second form))

        ((keywordp (first form))
         (format nil "~a~:[~;~%~]"
                 (render-element (first form) (rest form) make-part)
                 (member (first form) *blocks*)))

        (make-part
         (funcall make-part form))

        (t
         (error "nothing here makes ~s" form))))

(defun render-each (forms make-part)
  (mapcar (lambda (form) (render form make-part)) forms))

(defun render-all (forms &optional make-part)
  (join-texts "" (render-each forms make-part)))
