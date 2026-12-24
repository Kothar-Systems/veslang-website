;;;; Builds each listing of the guide and each program that a page shows as refused, and writes
;;;; what the compiler says of them to data/today.json.

(defpackage #:ves-website/tools/today
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text #:write-text)
  (:import-from #:ves-website/builder/common/json
                #:field #:list-values #:make-object #:write-json)
  (:import-from #:ves-website/builder/common/texts #:holds #:read-options #:split-lines)
  (:import-from #:ves-website/builder/guide/sources #:list-chapter-files)
  (:import-from #:ves-website/builder/listings/listings #:read-option)
  (:import-from #:ves-website/builder/listings/programs #:read-program)
  (:import-from #:ves-website/builder/listings/verdicts #:make-listing-key)
  (:import-from #:ves-website/tools/listings/guide-listings
                #:has-word #:is-empty #:listing-name #:listing-options #:listing-source
                #:make-listing #:read-listings #:read-stop)
  (:import-from #:ves-website/tools/listings/page-programs #:find-page-programs)
  (:import-from #:ves-website/tools/listings/verdicts
                #:judge-listing #:verdict-kind #:verdict-message #:verdict-needs)
  (:import-from #:ves-website/tools/running/commands #:with-work-folder)
  (:import-from #:ves-website/tools/running/threads #:map-in-parallel)
  (:import-from #:ves-website/tools/running/ves-projects
                #:*board-build* #:*linux-build* #:build-error-code #:build-error-text
                #:build-listings #:build-project #:run-project #:write-project)
  (:export #:main))

(in-package #:ves-website/tools/today)

(defparameter *threads* 3)

(defun find-option (listing name)
  (read-option name (read-options (listing-options listing))))

(defun fill-source (listing)
  "The listing with the code of its file, if it names one."
  (let ((file (find-option listing "file")))
    (if file
        (make-listing :name (listing-name listing)
                      :options (listing-options listing)
                      :source (read-program file))
        listing)))

(defun read-settings (listing)
  (format nil "proof = ~a~@[,~%    unprotected = [~a]~]"
          (or (find-option listing "level") "Errors")
          (find-option listing "unprotected")))

(defun judge-build-file (source)
  "Tries a build.ves on a small program for the same system."
  (let ((sample (if (holds "LinuxX86_64" source) "hex.ves" "blinky.ves")))
    (multiple-value-bind (code errors) (build-listings (list (read-program sample)) source)
      (let ((fault (first errors)))
        (make-object "verdict" (if (zerop code) "builds" "not yet")
                     "first" (if fault
                                 (format nil "~a ~a"
                                         (build-error-code fault)
                                         (build-error-text fault))
                                 ""))))))

(defun read-program-files (name main-file)
  "Pairs of a file under src and its text. The board and the test each bring a main file."
  (let ((parts (remove-if (lambda (path)
                            (member (pathname-name path) '("board" "test") :test #'string=))
                          (directory (locate "programs/" name "/*.ves")))))
    (cons (cons "main.ves" (read-text (locate "programs/" name "/" main-file)))
          (loop for path in parts
                collect (cons (file-namestring path) (read-text path))))))

(defun build-program (name main-file build)
  "The first line of what is wrong, or NIL. The program for this computer runs as well."
  (with-work-folder (folder)
    (write-project folder build (read-program-files name main-file))

    (multiple-value-bind (message code) (build-project folder)
      (cond ((not (zerop code)) (first (split-lines message)))
            ((string= main-file "test.ves")
             (write-text (locate "programs/" name "/output.txt") (run-project folder))
             nil)))))

(defun list-project-files (build-file)
  "Pairs of a file as it stands under src and its text."
  (let ((folder (uiop:pathname-directory-pathname build-file)))
    (loop for path in (directory (merge-pathnames "**/*.ves" folder))
          unless (equal path build-file)
            collect (cons (enough-namestring path folder) (read-text path)))))

(defun build-for-its-machine (build-file)
  (with-work-folder (folder)
    (write-project folder (read-text build-file) (list-project-files build-file))

    (multiple-value-bind (message code) (build-project folder)
      (unless (zerop code)
        (first (split-lines message))))))

(defun build-for-both (name)
  (or (build-program name "board.ves" *board-build*)
      (build-program name "test.ves" *linux-build*)))

(defun judge-program (name)
  "Builds a program for the machine that its build.ves names, or else for the board and Linux."
  (let* ((build-file (probe-file (locate "programs/" name "/build.ves")))
         (fault (if build-file
                    (build-for-its-machine build-file)
                    (build-for-both name))))
    (make-object "verdict" (if fault "not yet" "builds")
                 "first" (or fault ""))))

(defun judge-code (listing above)
  (let* ((verdict (judge-listing (listing-source listing)
                                 above
                                 (read-stop listing)
                                 (read-settings listing)))
         (message (verdict-message verdict))
         (needs (verdict-needs verdict))
         (entry (make-object "verdict" (verdict-kind verdict)
                             "first" (if (listp message) "" message))))
    (when (consp message)
      (setf (gethash "says" entry) message))

    (when needs
      (setf (gethash "needs" entry) needs))

    entry))

(defun judge-any (listing above)
  (let ((title (find-option listing "title"))
        (program (find-option listing "project")))
    (cond (program (judge-program program))
          ((equal title "build.ves") (judge-build-file (listing-source listing)))
          (t (judge-code listing above)))))

(defun is-code-listing (listing)
  "Whether later listings of the chapter may go on from this one."
  (not (or (read-stop listing)
           (find-option listing "project")
           (equal (find-option listing "title") "build.ves"))))

(defun list-tried-listings (chapter-path)
  (loop for listing in (mapcar #'fill-source (read-listings chapter-path))
        unless (or (is-empty listing) (has-word listing "shown"))
          collect listing))

(defun complete-entry (entry chapter)
  "The entry with the name of its chapter in front."
  (let ((complete (make-object "chapter" chapter)))
    (dolist (name '("verdict" "first" "says" "needs"))
      (when (field entry name)
        (setf (gethash name complete) (field entry name))))

    complete))

(defun judge-chapter (chapter-path)
  "Pairs of a key and an entry for the listings of one chapter, tried in their order."
  (let ((above '())
        (chapter (pathname-name chapter-path)))
    (loop for listing in (list-tried-listings chapter-path)
          for source = (listing-source listing)
          collect (cons (make-listing-key source)
                        (complete-entry (judge-any listing above) chapter))
          when (and (is-code-listing listing)
                    (not (member source above :test #'string=)))
            do (setf above (append above (list source))))))

(defun judge-refused-program (listing)
  (cons (make-listing-key (listing-source listing))
        (complete-entry (judge-code listing '()) (pathname-name (listing-name listing)))))

(defun judge-everything ()
  (let ((refused-programs (remove-if-not #'read-stop (find-page-programs))))
    (append (mapcar #'judge-refused-program refused-programs)
            (apply #'append (map-in-parallel *threads* #'judge-chapter (list-chapter-files))))))

(defun gather-entries (pairs)
  (let ((entries (make-object)))
    (loop for (key . entry) in pairs
          do (setf (gethash key entries) entry))

    entries))

(defun print-entry (entry)
  (let ((verdict (field entry "verdict"))
        (needs (field entry "needs")))
    (when needs
      (format t "~16a goes on from ~{~a~^, ~}~%" (field entry "chapter") needs))

    (unless (member verdict '("builds" "stops") :test #'string=)
      (format t "~16a ~8a ~a~%" (field entry "chapter") verdict (field entry "first")))))

(defun count-kind (kind entries)
  (count kind entries :key (lambda (entry) (field entry "verdict")) :test #'string=))

(defun main (words)
  (declare (ignore words))
  (let* ((entries-by-key (gather-entries (judge-everything)))
         (entries (list-values entries-by-key)))
    (write-json (locate "data/today.json") entries-by-key)
    (mapc #'print-entry entries)

    (format t "~d build, ~d stop, ~d not yet, ~d with a gap~%"
            (count-kind "builds" entries)
            (count-kind "stops" entries)
            (count-kind "not yet" entries)
            (count-kind "gap" entries))

    t))
