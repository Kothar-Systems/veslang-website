;;;; Folds the tables of a chapter into lists where they have no room.

(var longest-short-text 24)
(var pixels-for-three-columns 620)
(var pixels-for-sentences 480)
(var tables (select-all ".scroll > table:not(.index)"))

(defun has-three-columns (table)
  (*boolean (select "th:nth-child(3)" table)))

(defun is-short (cell)
  (<= (length (@ cell text-content)) longest-short-text))

(defun is-sentence (cell)
  (and (not (is-short cell))
       (not (select "code" cell))))

(defun find-right-edge (element)
  (@ (chain element (get-bounding-client-rect)) right))

(defun is-cut (cell)
  (let ((edge (find-right-edge cell))
        (is-too-wide (> (@ cell scroll-width) (1+ (@ cell client-width)))))
    (or is-too-wide
        (chain (select-all "code" cell) (some (lambda (code) (> (find-right-edge code) edge)))))))

(defun find-least-width (table)
  (cond ((has-three-columns table) pixels-for-three-columns)
        ((chain (select-all "td:first-child" table) (some is-sentence)) pixels-for-sentences)
        (t 0)))

(defun fold-table (table)
  (remove-class table "fold")

  (let ((is-narrow (< (@ table offset-width) (find-least-width table)))
        (is-tight (chain (select-all "td, th" table) (some is-cut))))
    (toggle-class table "fold" (or is-narrow is-tight))))

(defun fold-tables ()
  (do-each (table tables)
    (fold-table table)))

(defun mark-brief-table (table)
  (let ((is-brief (and (has-three-columns table)
                       (chain (select-all "td + td" table) (every is-short)))))
    (toggle-class table "brief" is-brief)))

(do-each (table tables)
  (mark-brief-table table))

(fold-tables)
(listen window "resize" fold-tables)
(chain document fonts ready (then fold-tables))
