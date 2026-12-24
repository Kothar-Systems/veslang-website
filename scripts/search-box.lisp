;;;; The box that searches the whole site.

(var letters-shown 150)

(var box (find-by-id "site-search"))
(var open-button (select ".search-button"))
(var input (find-by-id "find"))
(var hints (find-by-id "hints"))
(var side-input (find-by-id "side-find"))

(defun find-cut (text words)
  "Where to start, so that the first word stands in what is shown."
  (let ((found (max 0 (chain text (to-lower-case) (index-of (aref words 0))))))
    (if (< found 60)
        0
        (1+ (chain text (last-index-of " " (- found 30)))))))

(defun cut-text (text words)
  (let ((start (find-cut text words)))
    (+ (if start "… " "")
       (chain text (slice start (+ start letters-shown))))))

(defun write-row (link row words)
  (chain link append (apply link (chain search-list (make-heading row))))
  (chain link (append (chain search-list (make-element "span" (cut-text (@ row text) words))))))

(defun note-words (words)
  (setf (@ hints hidden) (> (length words) 0)))

(defun close-box ()
  (chain box (close)))

(var search (create input input
                    answers (find-by-id "found")
                    most-rows 30
                    write-row write-row
                    note-words note-words
                    leave close-box))

(defun open-box ()
  (chain box (show-modal))
  (chain input (select)))

(defun is-drawn (element)
  (> (@ element offset-width) 0))

(defun start-search ()
  "A wide page of the guide has a field in its side and no button."
  (if (is-drawn open-button)
      (open-box)
      (chain side-input (focus))))

(defun is-typing ()
  (chain document active-element (matches "input, textarea, select")))

(defun is-shortcut (event)
  (or (and (= (@ event key) "/")
           (not (is-typing)))
      (and (= (chain event key (to-lower-case)) "k")
           (or (@ event ctrl-key) (@ event meta-key)))))

(defun handle-shortcut (event)
  (when (and (is-shortcut event) (not (@ box open)))
    (chain event (prevent-default))
    (start-search)))

(defun handle-click (event)
  (when (or (= (@ event target) box)
            (chain event target (closest ".close")))
    (close-box)))

(defun use-hint (event)
  (let ((hint (chain event target (closest "button"))))
    (when hint
      (setf (@ input value) (@ hint text-content))
      (chain input (focus))

      (chain search-list (show-answers search)))))

(chain search-list (join-field search))

(listen open-button "click" open-box)
(listen box "click" handle-click)
(listen hints "click" use-hint)
(listen document "keydown" handle-shortcut)
