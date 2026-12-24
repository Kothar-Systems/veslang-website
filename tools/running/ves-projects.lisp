;;;; Turns listings into projects in Ves, then builds and runs them. The variable VES of the
;;;; shell names the compiler.

(defpackage #:ves-website/tools/running/ves-projects
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all #:register-groups-bind)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text #:write-text)
  (:import-from #:ves-website/builder/common/matches #:find-matches #:found-groups)
  (:import-from #:ves-website/builder/common/texts #:join-texts #:replace-text #:trim-line-ends)
  (:import-from #:ves-website/tools/running/commands
                #:run-command #:run-or-stop #:with-work-folder)
  (:export #:*board-build* #:*linux-build* #:build-error-code #:build-error-file
           #:build-error-line #:build-error-text #:build-listings #:build-project #:choose-file
           #:find-compiler #:read-sample #:run-project #:write-project))

(in-package #:ves-website/tools/running/ves-projects)

(defstruct build-error
  code text file line)

(defun find-compiler ()
  (or (uiop:getenv "VES") "ves"))

(defun read-sample (name)
  (read-text (locate "tools/projects/" name ".ves")))

(defparameter *linux-build* (read-sample "linux"))

(defparameter *noinit*
  (format nil "size = 111KiB }~%noinit: Region = Region { start = 0x2001_BC00, size = 1KiB }"))

(defun make-board-build ()
  "The project of the chip case, with a region that keeps its bytes through a reset."
  (let ((build (read-text (locate "cases/chip/build.ves"))))
    (replace-text (replace-text build "size = 112KiB }" *noinit*)
                  "[flash, sram]"
                  "[flash, sram, noinit]")))

(defparameter *board-build* (make-board-build))

(defun split-camel-case (word)
  (string-downcase (regex-replace-all "(?<=[a-z0-9])(?=[A-Z])" word "_")))

(defun choose-file (source)
  "The file under src that a listing belongs in."
  (or (register-groups-bind (module) ("(?m)^module ([\\w:]+)" source)
        (let ((words (cl-ppcre:split "::" module)))
          (format nil "~{~a~^/~}.ves" (mapcar #'split-camel-case words))))
      "main.ves"))

(defun pack-archive (folder name)
  "Packs programs/NAME.c into the archive libNAME.a that a listing asks for."
  (let ((c-source (locate "programs/" name ".c"))
        (object-file (merge-pathnames (uiop:strcat name ".o") folder))
        (archive (merge-pathnames (format nil "lib~a.a" name) folder)))
    (when (probe-file c-source)
      (run-or-stop (list "gcc" "-O2" "-c" c-source "-o" object-file))
      (run-or-stop (list "ar" "rcs" archive object-file)))))

(defun pack-archives (folder sources)
  (let* ((text (join-texts (string #\Newline) sources))
         (names (loop for match in (find-matches "(?m)^extern c \"lib(\\w+)\\.a\"" text)
                      collect (first (found-groups match)))))
    (dolist (name (remove-duplicates names :test #'string=))
      (pack-archive folder name))))

(defun write-project (folder build files)
  "FILES holds pairs of a name under src and its text."
  (write-text (merge-pathnames "build.ves" folder) build)

  (loop for (name . text) in files
        do (write-text (merge-pathnames (uiop:strcat "src/" name) folder) text)))

(defun build-project (folder)
  "Gives what the compiler says and its exit code.
It works out the values of a program with a deep stack, so the stack has no limit."
  (run-command (list "prlimit" "--stack=unlimited" (find-compiler) "build" folder)))

(defun run-project (folder)
  (nth-value 0 (run-command (list (merge-pathnames "build/program" folder)))))

(defun gather-files (sources)
  "Pairs of a file and its text. A project without a main file gets a reactor that idles."
  (let ((files '()))
    (dolist (source sources)
      (let ((file (assoc (choose-file source) files :test #'string=)))
        (if file
            (push source (cdr file))
            (push (list (choose-file source) source) files))))

    (unless (assoc "main.ves" files :test #'string=)
      (push (list "main.ves" (trim-line-ends (read-sample "idle"))) files))

    (loop for (name . texts) in files
          collect (cons name (format nil "~{~a~^~2%~}~%" (reverse texts))))))

(defun read-errors (message)
  (loop for match in (find-matches "error\\[(V\\d+)\\]: ([^\\n]*)\\nat ([\\w/.]+):(\\d+)" message)
        collect (destructuring-bind (code text file line) (found-groups match)
                  (make-build-error :code code :text text :file file :line (parse-integer line)))))

(defun build-listings (sources build)
  "Builds the listings as one project. Gives the exit code, the errors and the whole message."
  (with-work-folder (folder)
    (write-project folder build (gather-files sources))
    (pack-archives folder sources)

    (multiple-value-bind (message code) (build-project folder)
      (values code (read-errors message) message))))
