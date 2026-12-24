;;;; Tries tokens against the rules of a grammar, as Earley's recogniser does.

(defpackage #:ves-website/tools/grammar/parser
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/code/tokens #:token-kind #:token-text)
  (:import-from #:ves-website/builder/code/ves-tokens #:*keywords* #:is-one-of)
  (:import-from #:ves-website/tools/grammar/rules
                #:alternative-name #:alternative-number #:alternative-parts #:find-alternatives)
  (:export #:follow-rules))

(in-package #:ves-website/tools/grammar/parser)

;; An alternative that is read up to a dot, from the token where it began.
(defstruct state
  alternative dot origin)

;; All states before one token. WAITING has the states that wait for a rule, by its name.
(defstruct column
  (states '())
  (keys (make-hash-table))
  (waiting (make-hash-table :test #'equal)))

(defun is-match (part token)
  (let ((kind (token-kind token))
        (text (token-text token)))
    (cond ((find (char part 0) "\"'") (string= text part :start2 1 :end2 (1- (length part))))
          ((string= part "name") (and (equal kind "name") (not (is-one-of *keywords* text))))
          ((string= part "keyword") (and (equal kind "name") (is-one-of *keywords* text)))
          (t (equal kind part)))))

(defun find-next-part (state)
  "The part behind the dot, or NIL at the end."
  (let ((parts (alternative-parts (state-alternative state))))
    (and (< (state-dot state) (length parts))
         (svref parts (state-dot state)))))

(defun move-dot (state)
  (make-state :alternative (state-alternative state)
              :dot (1+ (state-dot state))
              :origin (state-origin state)))

(defun make-state-key (state)
  "One number for the alternative, the dot and the origin."
  (+ (ash (alternative-number (state-alternative state)) 40)
     (ash (state-dot state) 32)
     (state-origin state)))

(defun add-state (column state)
  "Gives the state when the column did not have it."
  (let ((key (make-state-key state)))
    (unless (gethash key (column-keys column))
      (setf (gethash key (column-keys column)) t)
      (push state (column-states column))
      (push state (gethash (find-next-part state) (column-waiting column)))

      state)))

(defun complete-rule (column name)
  "The states of a column that wait for a rule, with their dot behind it."
  (mapcar #'move-dot (gethash name (column-waiting column))))

(defun open-rule (alternatives place)
  (loop for alternative in alternatives
        collect (make-state :alternative alternative :dot 0 :origin place)))

(defun derive-states (rules columns place state empty-names)
  "The states that follow from one state before the next token."
  (let ((part (find-next-part state))
        (name (alternative-name (state-alternative state))))
    (if part
        (append (open-rule (find-alternatives rules part) place)
                (and (is-one-of empty-names part)
                     (list (move-dot state))))
        (complete-rule (aref columns (state-origin state)) name))))

(defun is-empty-rule (state place)
  "Whether the state ends where it began, so that its rule may stand for nothing."
  (and (null (find-next-part state))
       (= (state-origin state) place)))

(defun add-derived-states (rules columns place)
  "Fills a column with every state that its states lead to before the next token."
  (let* ((column (aref columns place))
         (unread-states (column-states column))
         (empty-names '()))
    (loop while unread-states
          do (let ((state (pop unread-states)))
               (dolist (derived (derive-states rules columns place state empty-names))
                 (when (add-state column derived)
                   (push derived unread-states)))

               (when (is-empty-rule state place)
                 (pushnew (alternative-name (state-alternative state)) empty-names
                          :test #'string=))))))

(defun read-next-token (rules column token)
  "The states of a column that go on past this token."
  (let ((next-column (make-column)))
    (dolist (state (column-states column))
      (let ((part (find-next-part state)))
        (when (and part (not (find-alternatives rules part)) (is-match part token))
          (add-state next-column (move-dot state)))))

    next-column))

(defun is-whole (column start)
  (some (lambda (state)
          (and (is-empty-rule state 0)
               (string= (alternative-name (state-alternative state)) start)))
        (column-states column)))

(defun open-first-column (rules start)
  (let ((column (make-column)))
    (dolist (state (open-rule (find-alternatives rules start) 0))
      (add-state column state))

    column))

(defun follow-rules (rules start tokens)
  "Gives how many tokens the rules can read, and whether that is all."
  (let ((columns (make-array (1+ (length tokens))))
        (last-place (length tokens)))
    (setf (aref columns 0) (open-first-column rules start))

    (loop for token in tokens
          for place from 0
          do (add-derived-states rules columns place)
             (setf (aref columns (1+ place))
                   (read-next-token rules (aref columns place) token)))

    (add-derived-states rules columns last-place)

    (values (position-if #'column-states columns :from-end t)
            (is-whole (aref columns last-place) start))))
