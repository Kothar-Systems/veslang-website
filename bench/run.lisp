;;;; Builds, runs and measures every benchmark, and writes the results as JSON. The first word is
;;;; the folder for the images, which stays between runs. Behind it may stand jobs=, platforms=
;;;; and languages= with names between commas, parallel= with a count of threads, and out= with
;;;; the file for the results. What that file already holds is not measured again.

(defpackage #:ves-website/bench/run
  (:use #:common-lisp)
  (:import-from #:ves-website/bench/build/builds
                #:*kinds* #:build-image #:build-start #:is-with-clang #:kind-language #:kind-mode
                #:name-kind)
  (:import-from #:ves-website/bench/build/image-size #:read-loaded-size)
  (:import-from #:ves-website/bench/build/machines
                #:run-by-steps #:run-in-avr-simulator #:run-in-emulator)
  (:import-from #:ves-website/bench/build/platforms
                #:*platforms* #:is-avr #:is-board #:is-this-machine #:platform-clang
                #:platform-machine #:platform-name)
  (:import-from #:ves-website/bench/build/projects #:count-traced-run)
  (:import-from #:ves-website/bench/build/runtimes #:build-rust-cores #:write-ada-runtimes)
  (:import-from #:ves-website/bench/expected/answers #:*job-names* #:format-answer)
  (:import-from #:ves-website/builder/common/files #:read-text)
  (:import-from #:ves-website/builder/common/json #:field #:make-object #:read-json #:write-json)
  (:import-from #:ves-website/builder/common/texts #:join-texts #:read-options)
  (:import-from #:ves-website/builder/listings/listings #:read-option)
  (:import-from #:ves-website/tools/running/threads #:map-in-parallel)
  (:export #:main))

(in-package #:ves-website/bench/run)

(defparameter *rounds* '(1 3 9))
(defparameter *threads* 10)

;; One program to measure.
(defstruct build
  platform kind job)

(defun run-on-board (platform image)
  "Gives the answer and the count that the emulator writes into a note."
  (let ((note (merge-pathnames "count" image)))
    (uiop:delete-file-if-exists note)

    (let ((answer (run-in-emulator platform image note)))
      (values answer (parse-integer (read-text note) :junk-allowed t)))))

(defun run-under-linux (platform image)
  (multiple-value-bind (output count)
      (count-traced-run (platform-machine platform) (merge-pathnames "trace" image) (list image))
    (values (string-trim '(#\Newline) output) count)))

(defun run-image (platform image)
  "Gives the answer, and the instructions or cycles that it took."
  (cond ((is-this-machine platform) (run-by-steps (list image)))
        ((is-avr platform) (run-in-avr-simulator platform image))
        ((is-board platform) (run-on-board platform image))
        (t (run-under-linux platform image))))

(defun count-work (platform image job rounds)
  "The work of a run, which has to give the right answer."
  (multiple-value-bind (answer count) (run-image platform image)
    (let ((wanted-answer (format-answer job rounds)))
      (unless (string= answer wanted-answer)
        (error "~d rounds gave ~s, wanted ~a" rounds answer wanted-answer)))

    count))

(defun add-work (row platform first-count last-count more-rounds)
  "The work of one round, without the start of the program."
  (when (and first-count last-count)
    (setf (gethash (if (is-avr platform) "cycles" "instructions") row)
          (round (- last-count first-count) more-rounds)))

  row)

(defun measure-build (work-folder build)
  "The size of an image and the work of one round."
  (let* ((platform (build-platform build))
         (kind (build-kind build))
         (job (build-job build))
         (most-rounds (if (is-this-machine platform) 3 9))
         (first-image (build-image work-folder platform kind job 1))
         (last-image (build-image work-folder platform kind job most-rounds)))
    (add-work (make-object "job" job
                           "platform" (platform-name platform)
                           "language" (kind-language kind)
                           "mode" (kind-mode kind)
                           "bytes" (read-loaded-size first-image))
              platform
              (count-work platform first-image job 1)
              (count-work platform last-image job most-rounds)
              (1- most-rounds))))

(defun name-build (build)
  (format nil "~a | ~a | ~a"
          (platform-name (build-platform build))
          (name-kind (build-kind build))
          (build-job build)))

(defun name-row (row)
  (format nil "~a | ~a ~a | ~a"
          (field row "platform") (field row "language") (field row "mode") (field row "job")))

(defun measure-or-complain (work-folder build)
  "The row of a build, or NIL when it fails or gives a wrong answer."
  (handler-case (measure-build work-folder build)
    (error (fault)
      (format t "~a | ~a~%" (name-build build) fault)
      (finish-output)

      nil)))

(defun is-chosen (name choice)
  "Whether a name stands in a list with commas. Without a list every name does."
  (or (null choice)
      (member name (uiop:split-string choice :separator ",") :test #'string=)))

(defun list-builds (options)
  (loop for platform in *platforms*
        when (is-chosen (platform-name platform) (read-option "platforms" options))
          append (loop for kind in *kinds*
                       when (and (is-chosen (kind-language kind) (read-option "languages" options))
                                 (or (string/= (platform-clang platform) "")
                                     (not (is-with-clang kind))))
                         append (loop for job in *job-names*
                                      when (is-chosen job (read-option "jobs" options))
                                        collect (make-build :platform platform
                                                            :kind kind
                                                            :job job)))))

(defun drop-measured (builds rows)
  (let ((measured (mapcar #'name-row rows)))
    (remove-if (lambda (build) (member (name-build build) measured :test #'string=)) builds)))

(defun prepare-platforms (work-folder platforms)
  (write-ada-runtimes work-folder)

  (when (some #'is-avr platforms)
    (build-rust-cores work-folder))

  (dolist (platform platforms)
    (dolist (rounds *rounds*)
      (build-start work-folder platform rounds))))

(defun make-row-key (row)
  "A space sorts before every letter, so C stands before C++."
  (join-texts " " (loop for name in '("job" "platform" "language" "mode")
                        collect (field row name))))

(defun write-rows (path rows)
  (write-json path (sort (copy-list rows) #'string< :key #'make-row-key) :indent 0))

(defun main (words)
  (let* ((work-folder (uiop:ensure-directory-pathname (first words)))
         (options (read-options (join-texts " " (rest words))))
         (path (read-option "out" options))
         (old-rows (and path (probe-file path) (read-json path)))
         (builds (drop-measured (list-builds options) old-rows))
         (threads (parse-integer (or (read-option "parallel" options)
                                     (princ-to-string *threads*)))))
    (ensure-directories-exist work-folder)
    (prepare-platforms work-folder (remove-duplicates (mapcar #'build-platform builds)))

    (let ((rows (remove nil (map-in-parallel threads
                                             (lambda (build)
                                               (measure-or-complain work-folder build))
                                             builds))))
      (format t "~d of ~d right~%" (length rows) (length builds))

      (when path
        (write-rows path (append old-rows rows)))

      (= (length rows) (length builds)))))
