;;;; The module names that the folder of the compiler holds.

(defpackage #:ves-website/tools/library/modules
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:split)
  (:import-from #:ves-website/builder/common/files #:read-text)
  (:import-from #:ves-website/builder/common/matches #:find-matches #:found-groups)
  (:import-from #:ves-website/builder/common/texts #:split-lines #:split-words)
  (:import-from #:ves-website/tools/running/commands #:run-command)
  (:export #:list-committed-names #:list-draft-names))

(in-package #:ves-website/tools/library/modules)

(defparameter *suites*
  (split-words "Math Random Net Alph Appliance Crypto Signal Telemetry Encoding Modbus Flight
                RadioControl Motor Lidar Sensor Rocket"))

(defun read-git (folder &rest words)
  (nth-value 0 (run-command (list* "git" "-C" folder words))))

(defun search-commit (folder options pattern &rest places)
  (apply #'read-git folder "grep" options pattern "HEAD" "--" places))

(defun list-first-groups (pattern text)
  (loop for match in (find-matches pattern text)
        collect (first (found-groups match))))

(defun list-declared-names (folder)
  (let ((declared (search-commit folder
                                 "-hoE"
                                 "^(module|driver|device) [A-Z][A-Za-z0-9:]*"
                                 "core"
                                 "stdlib"
                                 "chips")))
    (loop for line in (split-lines declared)
          for name = (second (split-words line))
          when name
            collect (string-right-trim ":" name))))

(defun list-chip-names (folder)
  (list-first-groups "(?m)^    (?:\\w+: )?([A-Z]\\w*)(?:::| at )"
                     (search-commit folder
                                    "-hE"
                                    "^    ([A-Z]\\w*::\\w+\\(|\\w+: [A-Z]\\w* at 0x)"
                                    "chips")))

(defun list-documented-names (folder)
  (list-first-groups "\\b([A-Z]\\w+)::[a-z]" (read-git folder "show" "HEAD:docs/reference.md")))

(defun list-suites (names)
  "The suites that have a module among the names."
  (let ((heads (mapcar (lambda (name) (first (split "::" name))) names)))
    (intersection *suites* heads :test #'string=)))

(defun list-committed-names (folder)
  "Every name a program can put before :: in the last commit."
  (let ((declared-names (list-declared-names folder)))
    (append declared-names
            (list-suites declared-names)
            (list-documented-names folder)
            (list-chip-names folder))))

(defun list-draft-names (folder)
  "The modules that lie in the working folder, in a commit or not."
  (loop for place in '("core/**/*.ves" "stdlib/**/*.ves")
        append (loop for path in (directory (merge-pathnames place folder))
                     append (list-first-groups "(?m)^module ([A-Z][A-Za-z0-9:]*)"
                                               (read-text path)))))
