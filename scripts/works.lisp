;;;; Folds the groups on a narrow screen and opens the one a link points into.

(var narrow (match-media "(max-width: 640px)"))
(var groups (select-all ".group"))

(defun open-linked-group ()
  (let* ((name (decode-u-r-i-component (chain location hash (slice 1))))
         (target (find-by-id name))
         (group (and target (chain target (closest ".group")))))
    (when group
      (setf (@ group open) t)
      (chain target (scroll-into-view)))))

(defun fold-groups ()
  (do-each (group groups)
    (setf (@ group open) (not (@ narrow matches))))

  (open-linked-group))

(listen narrow "change" fold-groups)
(listen window "hashchange" open-linked-group)

(fold-groups)
