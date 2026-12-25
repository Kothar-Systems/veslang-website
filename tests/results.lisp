;;;; Tests the list of every benchmark result.

(defpackage #:ves-website/tests/results
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser/browser-forms #:select #:select-all)
  (:import-from #:ves-website/builder/common/texts #:replace-text)
  (:import-from #:ves-website/tests/browser/page #:ask #:click #:fill-in #:open-page)
  (:import-from #:ves-website/tests/faults #:compare #:expect)
  (:export #:*tests*))

(in-package #:ves-website/tests/results)

(defun count-rows (page)
  (ask page '(length (select-all "#index tbody tr"))))

(defun read-column (page place)
  (ask page
       `(chain (select-all ,(format nil "#index tbody tr td:nth-child(~d)" place))
               (map (lambda (cell) (@ cell text-content))))))

(defun list-different (texts)
  (remove-duplicates texts :test #'string=))

(defun check-filters (site)
  (let ((page (open-page site "results.html")))
    (fill-in page "#search" "sha-256")
    (click page "#languages input[value=Rust]")

    (append (compare "the programs" (list-different (read-column page 1)) '("SHA-256"))
            (compare "the languages" (list-different (read-column page 3)) '("Rust")))))

(defun check-comparison (site)
  (let ((page (open-page site "results.html?program=sha256")))
    (click page "#languages input[value=Ves]")
    (click page "#languages input[value='C++']")
    (click page "#languages input[value=Rust]")

    (append (compare "the languages"
                     (sort (list-different (read-column page 3)) #'string<)
                     '("C++" "Rust" "Ves"))
            (compare "the address"
                     (ask page '(@ location search))
                     "?program=sha256&language=Ves&language=C%2B%2B&language=Rust"))))

(defun check-address (site)
  (let ((page (open-page site "results.html?q=sha-256&language=Rust")))
    (append (compare "the search" (ask page '(@ (select "#search") value)) "sha-256")
            (compare "the languages" (list-different (read-column page 3)) '("Rust")))))

(defun read-size (text)
  "The number in front of a text such as 1,122 bytes."
  (parse-integer (replace-text text "," "") :junk-allowed t))

(defun check-order (site)
  (let ((page (open-page site "results.html")))
    (click page "button[data-key=bytes]")

    (let ((sizes (mapcar #'read-size (read-column page 5))))
      (compare "the sizes" sizes (sort (copy-list sizes) #'<)))))

(defun check-more (site)
  (let* ((page (open-page site "results.html"))
         (first-count (count-rows page)))
    (click page "#more")

    (expect (> (count-rows page) first-count) "a click gives no more than ~d rows" first-count)))

(defparameter *tests*
  '(("words and lists narrow the results down" . check-filters)
    ("several languages stand side by side" . check-comparison)
    ("the address keeps what a reader asked for" . check-address)
    ("a click on a column sorts by it" . check-order)
    ("more rows come with a click" . check-more)))
