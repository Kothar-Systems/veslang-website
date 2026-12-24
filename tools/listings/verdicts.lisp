;;;; Says whether a listing builds or stops as the guide says, alone or behind earlier ones.

(defpackage #:ves-website/tools/listings/verdicts
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all #:scan #:split)
  (:import-from #:ves-website/builder/common/matches #:find-matches #:found-groups)
  (:import-from #:ves-website/builder/common/texts #:replace-text #:split-lines #:starts-with)
  (:import-from #:ves-website/tools/running/ves-projects
                #:*board-build* #:*linux-build* #:build-error-code #:build-error-file
                #:build-error-line #:build-error-text #:build-listings #:choose-file)
  (:export #:judge-listing #:verdict-kind #:verdict-message #:verdict-needs))

(in-package #:ves-website/tools/listings/verdicts)

;; KIND is builds, stops, gap or not yet. MESSAGE is a text, or a list of lines for a stop. NEEDS
;; has the names of the earlier listings that this one cannot do without.
(defstruct verdict
  kind (message "") needs)

(defparameter *declaration*
  "(?m)^(?:type |module |reactor )?([A-Za-z_][\\w:]*)(?=[(:<\\s])")

(defparameter *opening-words* '("use" "check" "type" "module" "reactor"))

(defun find-last-file (sources)
  (choose-file (first (last sources))))

(defun count-lines-above (sources)
  "How many lines of the last listing's file come from the listings before it."
  (loop with file = (find-last-file sources)
        for source in (butlast sources)
        when (string= (choose-file source) file)
          sum (1+ (length (split-lines source)))))

(defun is-code (line)
  (starts-with " " line))

(defun drop-source-lines (lines)
  "Leaves out the place and the source line below it, and keeps the code below a help line."
  (let ((kept-lines '()))
    (dolist (line lines)
      (let ((follows-help (and kept-lines
                               (or (starts-with "help:" (first kept-lines))
                                   (is-code (first kept-lines))))))
        (unless (or (scan "^(?:at [\\w/.]+:\\d+$|\\d+ functions of)" line)
                    (and (is-code line) (not follows-help)))
          (push line kept-lines))))

    (nreverse kept-lines)))

(defun count-from-listing (line lines-above)
  "The line of a message, with the numbers of lines counted from the listing's top."
  (regex-replace-all "on line (\\d+)(?! of)"
                     line
                     (lambda (words number)
                       (let ((line-number (parse-integer number)))
                         (if (> line-number lines-above)
                             (format nil "on line ~d" (- line-number lines-above))
                             words)))
                     :simple-calls t))

(defun read-message (output code lines-above)
  "The message with this code, without source lines."
  (let* ((start (search (format nil "error[~a]" code) output))
         (message (first (split "\\nerror\\[" (subseq output start))))
         (lines (remove-if-not (lambda (line) (scan "\\S" line)) (split-lines message))))
    (loop for line in (drop-source-lines lines)
          collect (count-from-listing line lines-above))))

(defun is-expected-stop (errors stop file lines-above)
  "Whether the build stops at this place, and for no other reason."
  (destructuring-bind (stop-code . stop-line) stop
    (and errors
         (every (lambda (fault) (string= (build-error-code fault) stop-code)) errors)
         (some (lambda (fault)
                 (and (string= (build-error-file fault) (uiop:strcat "src/" file))
                      (= (build-error-line fault) (+ stop-line lines-above))))
               errors))))

(defun describe-error (fault)
  (format nil "~a ~a (~a:~d)"
          (build-error-code fault)
          (build-error-text fault)
          (build-error-file fault)
          (build-error-line fault)))

(defun try-project (sources stop build)
  "A verdict when all goes as the guide says. Else NIL, and what came instead."
  (let ((lines-above (count-lines-above sources))
        (file (find-last-file sources)))
    (multiple-value-bind (code errors output) (build-listings sources build)
      (cond ((and stop (is-expected-stop errors stop file lines-above))
             (make-verdict :kind "stops"
                           :message (read-message output (car stop) lines-above)))
            ((and (zerop code) (not stop)) (make-verdict :kind "builds"))
            ((zerop code) (values nil "it builds"))
            (errors (values nil (describe-error (first errors))))
            (t (values nil ""))))))

(defun try-build (sources stop settings)
  "Builds the last listing with those before it, for a computer and then for a board."
  (flet ((try (build)
           (try-project sources stop (replace-text build "proof = Errors" settings))))
    (multiple-value-bind (verdict linux-message) (try *linux-build*)
      (if verdict
          verdict
          (multiple-value-bind (verdict board-message) (try *board-build*)
            (values verdict
                    (if (string= board-message "") linux-message board-message)))))))

(defun list-declared-names (source)
  (loop for match in (find-matches *declaration* source)
        for (name) = (found-groups match)
        unless (member name *opening-words* :test #'string=)
          collect (string-right-trim ":" name)))

(defun is-named-in (name sources)
  (some (lambda (source) (scan (format nil "\\b~a\\b" name) source)) sources))

(defun find-name (source users)
  "The first name a listing declares that one of the users mentions."
  (let ((names (list-declared-names source)))
    (or (find-if (lambda (name) (is-named-in name users)) names)
        (first names))))

(defun drop-unneeded (source above stop settings)
  "The earlier listings that this one cannot do without."
  (let ((needed above))
    (dolist (candidate above)
      (let ((fewer (remove candidate needed :test #'string=)))
        (when (try-build (append fewer (list source)) stop settings)
          (setf needed fewer))))

    needed))

(defun judge-with-needed (source above stop settings)
  "The verdict of a listing that goes on from earlier ones, with the names of these."
  (let* ((needed (drop-unneeded source above stop settings))
         (verdict (try-build (append needed (list source)) stop settings)))
    (setf (verdict-needs verdict)
          (loop for (text . others) on needed
                collect (find-name text (cons source others))))

    verdict))

(defun judge-listing (source above stop settings)
  (multiple-value-bind (verdict message) (try-build (list source) stop settings)
    (if verdict
        verdict
        (multiple-value-bind (verdict later-message)
            (try-build (append above (list source)) stop settings)
          (let ((message (if (string= later-message "") message later-message)))
            (cond (verdict (judge-with-needed source above stop settings))
                  ((string= message "it builds") (make-verdict :kind "gap" :message message))
                  (t (make-verdict :kind "not yet" :message message))))))))
