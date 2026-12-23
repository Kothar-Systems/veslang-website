;;;; Writes the pages, or runs the part that the first word names, such as tools/check.

(load (merge-pathnames "quicklisp/setup.lisp" (user-homedir-pathname)))

(defparameter *system-file* (merge-pathnames "ves-website.asd" *load-truename*))

(defun run-part (path words)
  "Every part has a function main, which takes the other words and says whether all went well."
  (let ((name (format nil "ves-website/~a" path)))
    (asdf:load-asd *system-file*)
    (ql:quickload (list "ves-website" name) :silent t)

    (uiop:symbol-call (string-upcase name) '#:main words)))

(let ((words (uiop:command-line-arguments)))
  (sb-ext:exit :code (if (run-part (or (first words) "builder/main") (rest words)) 0 1)))
