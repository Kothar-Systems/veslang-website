;;;; Joins a field with the list of its answers. A search is a record with these parts:
;;;; input, answers, most-rows, write-row for the words of a link, note-words for each change of the
;;;; field, and leave for when the reader follows an answer.

(defun make-element (tag text)
  (let ((element (chain document (create-element tag))))
    (setf (@ element text-content) text)

    element))

(defun is-code (row)
  (or (= (@ row kind) "call")
      (= (@ row kind) "word")))

(defun make-heading (row)
  "The title of the answer, and the page that it is on."
  (list (make-element (if (is-code row) "code" "b") (@ row title))
        (make-element "i" (@ row page))))

(defun make-item (search row words)
  (let ((item (chain document (create-element "li")))
        (link (chain document (create-element "a"))))
    (setf (@ link href) (chain search-index (find-address row)))

    (chain search (write-row link row words))
    (chain item (append link))

    item))

(defun make-empty-item (query)
  (let ((item (make-element "li" (+ "Nothing on this site has “" query "”."))))
    (setf (@ item class-name) "none")

    item))

(defun list-items (search query words)
  (let ((rows (if (length words) (chain search-index (find-rows query words)) (list))))
    (if (and (length words)
             (not (length rows))
             (chain search-index (is-loaded)))
        (list (make-empty-item query))
        (chain rows
               (slice 0 (@ search most-rows))
               (map (lambda (row) (make-item search row words)))))))

(defun show-answers (search)
  (let* ((query (chain search input value (trim)))
         (words (chain search-index (pick-words query)))
         (items (list-items search query words)))
    (chain search (note-words words))
    (setf (@ search chosen) -1
          (@ search answers inner-h-t-m-l) "")

    (do-each (item items)
      (chain search answers (append item)))

    (setf (@ search answers scroll-top) 0)))

(defun mark-link (link)
  (add-class link "on")
  (chain link (scroll-into-view (create block "nearest"))))

(defun find-next-place (chosen step count)
  "Goes round at both ends. Before the first step the place is -1."
  (if (and (< chosen 0) (< step 0))
      (1- count)
      (rem (+ chosen step count) count)))

(defun choose-answer (search step)
  (let* ((links (select-all "a" (@ search answers)))
         (old-link (aref links (@ search chosen))))
    (when old-link
      (remove-class old-link "on"))

    (when (length links)
      (setf (@ search chosen) (find-next-place (@ search chosen) step (length links)))
      (mark-link (aref links (@ search chosen))))))

(defun follow-answer (search)
  (let ((link (aref (select-all "a" (@ search answers)) (max (@ search chosen) 0))))
    (when link
      (chain search (leave))
      (setf (@ location href) (@ link href)))))

(defun find-key-action (search key)
  (case key
    ("ArrowDown" (lambda () (choose-answer search 1)))
    ("ArrowUp" (lambda () (choose-answer search -1)))
    ("Enter" (lambda () (follow-answer search)))
    (t nil)))

(defun handle-key (search event)
  (let ((action (find-key-action search (@ event key))))
    (when action
      (chain event (prevent-default))
      (action))))

(defun handle-click (search event)
  (when (chain event target (closest "a"))
    (chain search (leave))))

(defun join-field (search)
  "The index loads when the reader first comes to the field."
  (let ((show (lambda () (show-answers search))))
    (listen (@ search input) "focus" (lambda () (chain search-index (load-rows show))))
    (listen (@ search input) "input" show))

  (listen (@ search input) "keydown" (lambda (event) (handle-key search event)))
  (listen (@ search answers) "click" (lambda (event) (handle-click search event))))

(var search-list (create make-element make-element
                         make-heading make-heading
                         join-field join-field
                         show-answers show-answers))

(share search-list)
