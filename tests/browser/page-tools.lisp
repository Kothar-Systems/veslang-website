;;;; What the checks of the layout need inside of a page, in Parenscript.

(defpackage #:ves-website/tests/browser/page-tools
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/browser/browser-forms #:share)
  (:export #:*page-tools*))

(in-package #:ves-website/tests/browser/page-tools)

(defparameter *page-tools*
  '((var closed "details:not([open]) > :not(summary)")

    (defun is-visible (element)
      (let ((style (get-computed-style element)))
        (and (/= (@ style visibility) "hidden")
             (/= (@ style display) "none")
             (> (*number (@ style opacity)) 0.05)
             (not (chain element (closest (+ "[hidden], " closed)))))))

    (defun select-text (node)
      (let ((range (chain document (create-range))))
        (chain range (select-node-contents node))

        range))

    (defun find-box (element)
      (chain element (get-bounding-client-rect)))

    (defun list-text-nodes (root)
      "The nodes with words that a reader sees."
      (let ((walker (chain document
                           (create-tree-walker root (@ *node-filter +show_text+))))
            (nodes (list)))
        (loop while (chain walker (next-node))
              do (let ((node (@ walker current-node)))
                   (when (and (chain node text-content (trim))
                              (is-visible (@ node parent-element)))
                     (chain nodes (push node)))))

        nodes))

    (defun cut-text (text)
      (chain text (trim) (replace (regex "/\\s+/g") " ") (slice 0 30)))

    (defun name-element (element)
      (let ((first-class (aref (@ element class-list) 0)))
        (+ (chain element tag-name (to-lower-case))
           (if first-class (+ "." first-class) ""))))

    (share is-visible select-text find-box list-text-nodes cut-text name-element)))
