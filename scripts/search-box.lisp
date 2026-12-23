;;;; The box that searches the whole site. The index loads when somebody first opens it.

(var index-address (@ document current-script dataset index))
(var root-address (@ document current-script dataset up))
(var letters-shown 150)

(var box (find-by-id "site-search"))
(var open-button (select ".search-button"))
(var input (find-by-id "find"))
(var answers (find-by-id "found"))
(var hints (find-by-id "hints"))
(var state (create is-asked false chosen -1))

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

(defun make-element (tag text)
  (let ((element (chain document (create-element tag))))
    (setf (@ element text-content) text)

    element))

(defun make-item (row words)
  (let ((item (chain document (create-element "li")))
        (link (chain document (create-element "a"))))
    (setf (@ link href) (+ root-address (@ row link)))

    (chain link (append (make-element (if (= (@ row kind) "call") "code" "b") (@ row title))
                        (make-element "i" (@ row page))
                        (make-element "span" (cut-text (@ row text) words))))

    (chain item (append link))

    item))

(defun make-empty-item (query)
  (let ((item (make-element "li" (+ "Nothing on this site has “" query "”."))))
    (setf (@ item class-name) "none")

    item))

(defun list-items (query words)
  (let ((rows (if (length words) (chain search-index (find-rows query words)) (list))))
    (if (and (length words)
             (not (length rows))
             (chain search-index (is-loaded)))
        (list (make-empty-item query))
        (chain rows (map (lambda (row) (make-item row words)))))))

(defun show-answers ()
  (let* ((query (chain input value (trim)))
         (words (chain search-index (pick-words query)))
         (items (list-items query words)))
    (setf (@ state chosen) -1
          (@ hints hidden) (> (length words) 0)
          (@ answers inner-h-t-m-l) "")

    (do-each (item items)
      (chain answers (append item)))

    (setf (@ answers scroll-top) 0)))

(defun mark-link (link)
  (add-class link "on")
  (chain link (scroll-into-view (create block "nearest"))))

(defun choose-answer (step)
  (let* ((links (select-all "a" answers))
         (count (length links))
         (old-link (aref links (@ state chosen))))
    (when old-link
      (remove-class old-link "on"))

    (when count
      (setf (@ state chosen) (rem (+ (@ state chosen) step count) count))
      (mark-link (aref links (@ state chosen))))))

(defun follow-answer ()
  (let ((link (aref (select-all "a" answers) (max (@ state chosen) 0))))
    (when link
      (chain box (close))
      (setf (@ location href) (@ link href)))))

(defun open-box ()
  (unless (@ state is-asked)
    (setf (@ state is-asked) t)
    (chain search-index (load-rows index-address show-answers)))

  (chain box (show-modal))
  (chain input (select)))

(defun find-key-action (key)
  (case key
    ("ArrowDown" (lambda () (choose-answer 1)))
    ("ArrowUp" (lambda () (choose-answer -1)))
    ("Enter" follow-answer)
    (t nil)))

(defun handle-key (event)
  (let ((action (find-key-action (@ event key))))
    (when action
      (chain event (prevent-default))
      (action))))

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
    (open-box)))

(defun handle-click (event)
  (when (or (= (@ event target) box)
            (chain event target (closest "#found a, .close")))
    (chain box (close))))

(defun use-hint (event)
  (let ((hint (chain event target (closest "button"))))
    (when hint
      (setf (@ input value) (@ hint text-content))
      (chain input (focus))

      (show-answers))))

(listen open-button "click" open-box)
(listen input "input" show-answers)
(listen input "keydown" handle-key)
(listen box "click" handle-click)
(listen hints "click" use-hint)
(listen document "keydown" handle-shortcut)
