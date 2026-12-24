;;;; What five languages do with the famous bugs, as cases/run found it.

(defpackage #:ves-website/builder/listings/verdict-table
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/json #:field)
  (:import-from #:ves-website/builder/common/texts #:join-lines #:split-words)
  (:import-from #:ves-website/builder/html/html #:element)
  (:import-from #:ves-website/builder/listings/cases #:find-tool-result #:has-tool-result)
  (:export #:count-refused #:make-verdict-table))

(in-package #:ves-website/builder/listings/verdict-table)

;; The case, the page that shows it and the words for it.
(defparameter *bugs*
  '(("key" "why" "A compare that leaks the key")
    ("boeing787" "index" "A counter that runs out")
    ("thruster" "index" "A wait with no end")
    ("chip" "index" "A buffer read during DMA")
    ("orbiter" "index" "Two units mixed")
    ("server" "index" "A length from outside")
    ("motor" "why" "Two drivers on one pin")
    ("brake" "why" "A command nobody handled")
    ("hits" "why" "A plain variable shared with an interrupt")
    ("brackets" "why" "Recursion with no limit")
    ("flash" "index" "A memory that wears out")
    ("watch" "why" "A light left on")
    ("flags" "why" "Two operators in the wrong order")))

(defparameter *languages* '(("C" . "c") ("C++" . "cpp") ("Rust" . "rs") ("Ada" . "adb")))

(defparameter *count-words*
  (split-words "no one two three four five six seven eight nine ten eleven twelve thirteen"))

(defun is-refused (case-name)
  (has-tool-result case-name "stop"))

(defun list-verdicts (case-name)
  "Pairs of a language and its verdict."
  (append (loop for (language . ending) in *languages*
                collect (cons language
                              (field (find-tool-result case-name ending) "verdict")))
          (list (cons "Ves" (if (is-refused case-name) "Won't build" "Cleans up")))))

(defun make-verdict-row (case-name address words)
  (element "tr" nil
           (element "td" nil (element "a" (list :href address) words))
           (loop for (language . verdict) in (list-verdicts case-name)
                 collect (element "td"
                                  (list :class (if (string= verdict "Builds") "let" "got")
                                        :data-in language)
                                  verdict))))

(defun find-address (case-name page current-page)
  (format nil "~:[~a.html~;~*~]#~a" (string= page current-page) page case-name))

(defun make-heading-row ()
  (element "tr" nil
           (loop for heading in `("Bug" ,@(mapcar #'car *languages*) "Ves")
                 collect (element "th" nil heading))))

(defun make-verdict-table (current-page)
  (element "table" '(:class "rows verdicts")
           (join-lines
            (cons (make-heading-row)
                  (loop for (case-name page words) in *bugs*
                        for address = (find-address case-name page current-page)
                        collect (make-verdict-row case-name address words))))))

(defun count-refused ()
  "The count as a word."
  (nth (count-if #'is-refused *bugs* :key #'first) *count-words*))
