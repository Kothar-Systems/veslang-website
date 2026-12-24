;;;; Tests that boxes beside each other line up, whatever tab is open.

(defpackage #:ves-website/tests/pairs
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser/browser-forms #:do-each #:select #:select-all)
  (:import-from #:ves-website/tests/browser/page #:*desktop* #:check-pages)
  (:export #:*tests*))

(in-package #:ves-website/tests/pairs)

(defparameter *find-crooked-pairs*
  '((var faults (list))

    (defun is-open (pane)
      (= (@ (get-computed-style pane) visibility) "visible"))

    (defun list-edges (tabs)
      "The heights where a box begins, where its code and its verdict begin, and where it ends."
      (let* ((pane (chain (select-all ":scope > .pane" tabs) (find is-open)))
             (code (select ".code" pane)))
        (chain (list (@ (find-box tabs) top)
                     (@ (find-box (@ code first-element-child)) top)
                     (@ (find-box (@ code last-element-child)) top)
                     (@ (find-box code) bottom))
               (map (lambda (edge) (round edge)))
               (join " "))))

    (defun check-pair (pair name)
      (let ((left (list-edges (aref (@ pair children) 0)))
            (right (list-edges (aref (@ pair children) 1))))
        (when (/= left right)
          (chain faults (push (+ name ": " left " beside " right))))))

    (do-each (pair (select-all ".pair.proof"))
      (let ((name (@ (chain pair (closest "section")) id)))
        (check-pair pair name)

        (do-each (choice (select-all "input" pair))
          (chain choice (click))
          (check-pair pair (+ name " with " (@ choice id))))))

    faults))

(defun check-pairs (site)
  (check-pages site '("index.html" "why.html") (list *desktop*) *find-crooked-pairs*))

(defparameter *tests* '(("boxes beside each other line up" . check-pairs)))
