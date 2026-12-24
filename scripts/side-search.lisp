;;;; The search in the side of the guide. Its answers stand in place of the contents.

(var side (select ".side"))
(var input (find-by-id "side-find"))

(defun write-row (link row)
  (chain link append (apply link (chain search-list (make-heading row)))))

(defun note-words (words)
  (toggle-class side "seeking" (> (length words) 0)))

(defun leave ()
  "The page may stay the same, so the contents come back."
  (setf (@ input value) "")
  (remove-class side "seeking"))

(defun handle-escape (event)
  (when (and (= (@ event key) "Escape") (@ input value))
    (chain event (prevent-default))
    (leave)))

(listen input "keydown" handle-escape)

(chain search-list (join-field (create input input
                                       answers (find-by-id "side-found")
                                       most-rows 14
                                       write-row write-row
                                       note-words note-words
                                       leave leave)))
