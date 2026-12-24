;;;; Builds the benchmarks in every language for every platform.

(defpackage #:ves-website/bench/build/builds
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:regex-replace-all #:scan)
  (:import-from #:ves-website/bench/build/link-script #:make-link-script)
  (:import-from #:ves-website/bench/build/platforms
                #:is-avr #:platform-ada-tools #:platform-c-tools #:platform-clang
                #:platform-defines #:platform-flags #:platform-name #:platform-rust
                #:platform-rust-cpu #:platform-ves)
  (:import-from #:ves-website/bench/build/runtimes #:find-ada-runtime #:find-system-root)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text #:write-text)
  (:import-from #:ves-website/builder/common/texts
                #:holds #:replace-text #:split-at-first #:split-lines #:split-words)
  (:import-from #:ves-website/tools/running/commands #:run-command)
  (:import-from #:ves-website/tools/running/ves-projects #:find-compiler)
  (:export #:*kinds* #:build-image #:build-start #:is-with-clang #:kind-language #:kind-mode
           #:name-kind))

(in-package #:ves-website/bench/build/builds)

;; One way to build, with the ending of its source files.
(defstruct (kind (:constructor make-kind (language mode ending)))
  language mode ending)

(defparameter *kinds*
  (list (make-kind "Ves" "release" "ves")
        (make-kind "Ves" "release --keep-rules" "ves")
        (make-kind "C" "GCC -O2" "c")
        (make-kind "C" "GCC -Os" "c")
        (make-kind "C" "Clang -O2" "c")
        (make-kind "C" "Clang -Oz" "c")
        (make-kind "C" "GCC -O3" "c")
        (make-kind "C" "Clang -O3" "c")
        (make-kind "C++" "GCC -O2" "cpp")
        (make-kind "C++" "GCC -Os" "cpp")
        (make-kind "Rust" "opt-level=3" "rs")
        (make-kind "Rust" "opt-level=z" "rs")
        (make-kind "Ada" "GNAT -O2" "adb")
        (make-kind "Ada" "GNAT -Os" "adb")))

(defparameter *start-kind* (make-kind "C" "GCC -Os" "c"))

(defparameter *lean-flags*
  '("-ffreestanding" "-ffunction-sections" "-fdata-sections" "-fno-asynchronous-unwind-tables"
    "-fno-unwind-tables" "-fno-stack-protector" "-fno-pic"))

(defparameter *c-flags* '("-std=c17"))

(defparameter *cpp-flags*
  '("-std=c++20" "-fno-exceptions" "-fno-rtti" "-fno-threadsafe-statics"))

(defparameter *rust-flags*
  '("--edition" "2021" "--crate-type" "staticlib" "-C" "panic=abort" "-C" "codegen-units=1"
    "-C" "lto=fat" "-C" "relocation-model=static"))

(defparameter *start-flags* '("-fno-builtin" "-fno-tree-loop-distribute-patterns"))

(defparameter *link-flags*
  '("-nostdlib" "-static" "-Wl,--gc-sections,--build-id=none,-s,--no-warn-rwx-segments"))

(defparameter *seconds-to-build* 600)

(defun name-kind (kind)
  "The language and the mode, such as C GCC -O2."
  (format nil "~a ~a" (kind-language kind) (kind-mode kind)))

(defun is-with-clang (kind)
  (holds "Clang" (kind-mode kind)))

(defun find-complaint (output)
  "The first line of a tool about an error, or its first line of any kind."
  (let ((lines (split-lines (string-trim '(#\Newline) output))))
    (or (find-if (lambda (line) (scan "error|undefined|fault|overflow" line)) lines)
        (first lines))))

(defun run-build-step (words &key folder)
  (multiple-value-bind (output code)
      (run-command words :folder folder :seconds *seconds-to-build*)
    (unless (eql code 0)
      (error "~a" (find-complaint output)))))

(defun name-folder (kind)
  (regex-replace-all "[^a-z0-9]+"
                     (string-downcase (format nil "~a ~a" (kind-ending kind) (kind-mode kind)))
                     "-"))

(defun find-source (job ending)
  (locate "bench/jobs/" job "/" job "." ending))

(defun find-level (kind)
  "The last word of a mode, such as -O2."
  (first (last (split-words (kind-mode kind)))))

(defun choose-ada-compiler (platform)
  (let ((tools (platform-ada-tools platform)))
    (format nil "~agcc~:[~;-14~]" tools (string= tools "aarch64-linux-gnu-"))))

(defun has-program (name)
  (eql (nth-value 1 (run-command (list "which" name))) 0))

(defun choose-cpp-compiler (tools)
  "A toolchain without a compiler for C++ borrows the one that CC1PLUS names."
  (let ((compiler (uiop:strcat tools "g++")))
    (if (has-program compiler)
        (list compiler)
        (list (uiop:strcat tools "gcc") "-B" (uiop:getenv "CC1PLUS")))))

(defun choose-compiler (platform kind)
  "The compiler of a kind in C, C++ or Ada with the flags of the platform."
  (let ((language (kind-language kind))
        (tools (platform-c-tools platform)))
    (append (cond ((is-with-clang kind)
                   (list "clang" (format nil "--target=~a" (platform-clang platform))))
                  ((string= language "Ada") (list (choose-ada-compiler platform)))
                  ((string= language "C") (list (uiop:strcat tools "gcc")))
                  (t (choose-cpp-compiler tools)))
            (platform-flags platform))))

(defun build-ves-image (platform kind job rounds folder)
  "Builds with the first compiler, whose programs hold the count of rounds."
  (let ((source (merge-pathnames (uiop:strcat job ".ves") folder))
        (image (merge-pathnames "image" folder)))
    (write-text source
                (replace-text (read-text (find-source job "ves"))
                              "reps uint32 = 1;"
                              (format nil "reps uint32 = ~d;" rounds)))

    (run-build-step (append (list (find-compiler) "release")
                            (and (holds "keep" (kind-mode kind)) '("--keep-rules"))
                            (list "--target" (platform-ves platform) source "-o" image)))

    image))

(defun list-rust-flags (work-folder platform kind)
  "Rust writes the path of a source into the program, and the folder must not change its size."
  (let ((level (nth-value 1 (split-at-first "=" (kind-mode kind))))
        (cpu (platform-rust-cpu platform))
        (jobs-folder (uiop:native-namestring (locate "bench/jobs/"))))
    (append *rust-flags*
            (list "-C" (format nil "opt-level=~a" level)
                  "--target" (platform-rust platform)
                  "--remap-path-prefix" (format nil "~a=" jobs-folder))
            (and (string/= cpu "")
                 (list "-C" (format nil "target-cpu=~a" cpu)))
            (and (is-avr platform)
                 (list "-Z" "unstable-options"
                       "--sysroot" (find-system-root work-folder cpu))))))

(defun build-rust-library (work-folder platform kind job library)
  (run-build-step (append (and (is-avr platform) '("env" "RUSTC_BOOTSTRAP=1"))
                          '("rustc")
                          (list-rust-flags work-folder platform kind)
                          (list (find-source job "rs") "-o" library))))

(defun build-ada-object (work-folder platform kind job object-file)
  (let ((source (find-source job "adb"))
        (runtime (find-ada-runtime work-folder (is-avr platform))))
    (run-build-step (append (choose-compiler platform kind)
                            (list "-c" (find-level kind) "-gnat2022")
                            *lean-flags*
                            (list (format nil "--RTS=~a" (uiop:native-namestring runtime))
                                  (format nil "-I~a" (uiop:native-namestring
                                                      (uiop:pathname-directory-pathname source)))
                                  source "-o" object-file))
                    :folder (uiop:pathname-directory-pathname object-file))))

(defun build-c-object (platform kind job object-file)
  (run-build-step (append (choose-compiler platform kind)
                          (list "-c" (find-level kind))
                          *lean-flags*
                          (if (string= (kind-language kind) "C++") *cpp-flags* *c-flags*)
                          (list (find-source job (kind-ending kind)) "-o" object-file))))

(defun find-build-folder (work-folder platform kind name)
  (merge-pathnames (format nil "~a/~a/~a/" (platform-name platform) (name-folder kind) name)
                   work-folder))

(defun build-object (work-folder platform kind job)
  "The compiled job, which images with other numbers of rounds share."
  (let* ((language (kind-language kind))
         (name (if (string= language "Rust") "bench.a" (uiop:strcat job ".o")))
         (folder (find-build-folder work-folder platform kind job))
         (object-file (merge-pathnames name folder)))
    (unless (probe-file object-file)
      (ensure-directories-exist object-file)

      (cond ((string= language "Rust")
             (build-rust-library work-folder platform kind job object-file))

            ((string= language "Ada")
             (build-ada-object work-folder platform kind job object-file))

            (t
             (build-c-object platform kind job object-file))))

    object-file))

(defun find-layout (work-folder platform)
  (merge-pathnames (format nil "start/~a.ld" (platform-name platform)) work-folder))

(defun build-start (work-folder platform rounds)
  "The start-up code of a platform, with its link script beside it."
  (let ((object-file (merge-pathnames (format nil "start/~a-~d.o" (platform-name platform) rounds)
                                      work-folder)))
    (unless (probe-file object-file)
      (write-text (find-layout work-folder platform) (make-link-script platform))

      (run-build-step (append (choose-compiler platform *start-kind*)
                              '("-c" "-Os")
                              *lean-flags*
                              *start-flags*
                              (loop for name in (append (platform-defines platform)
                                                        (list (format nil "REPS=~d" rounds)))
                                    collect (uiop:strcat "-D" name))
                              (list (locate "bench/start/start.c") "-o" object-file))))

    object-file))

(defun link-image (work-folder platform job-object start-object image)
  (run-build-step (append (choose-compiler platform *start-kind*)
                          *link-flags*
                          (list "-T" (find-layout work-folder platform) start-object job-object)
                          (and (string/= (platform-name platform) "x86-32") '("-lgcc"))
                          (list "-o" image))))

(defun build-image (work-folder platform kind job &optional (rounds 1))
  "BUILD-START has to make the start-up code first when several threads build."
  (let* ((folder (find-build-folder work-folder platform kind (format nil "~a-~d" job rounds)))
         (image (merge-pathnames "image" folder)))
    (ensure-directories-exist folder)

    (if (string= (kind-language kind) "Ves")
        (build-ves-image platform kind job rounds folder)
        (link-image work-folder
                    platform
                    (build-object work-folder platform kind job)
                    (build-start work-folder platform rounds)
                    image))

    image))
