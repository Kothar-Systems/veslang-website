;;;; The blocks of Ves that reach over several lines.

(defpackage #:ves-website/builder/code/ves-blocks
  (:use #:common-lisp)
  (:import-from #:cl-ppcre #:scan)
  (:import-from #:ves-website/builder/code/tokens #:token-kind)
  (:import-from #:ves-website/builder/code/ves-tokens #:split-ves)
  (:import-from #:ves-website/builder/common/texts #:holds #:starts-with)
  (:export #:find-blocks-after #:make-open-blocks #:open-blocks-claims #:open-blocks-doc
           #:open-blocks-layout))

(in-package #:ves-website/builder/code/ves-blocks)

;; The blocks that are open where a line starts.
(defstruct open-blocks
  doc claims layout)

(defun trim-line (line)
  (string-trim '(#\Space #\Tab) line))

(defun has-open-doc (line)
  (oddp (count :doc (split-ves line) :key #'token-kind)))

(defun has-open-claims (line was-open)
  (or (holds "$ {" line)
      (and was-open (not (starts-with "}" (trim-line line))))))

(defun has-open-layout (line was-open)
  (or (and (scan "[:=] layout \\{" line) t)
      (and was-open (not (starts-with "}" line)))))

(defun find-blocks-after (line blocks)
  (if (open-blocks-doc blocks)
      (make-open-blocks :doc (string/= (trim-line line) "\"\"\"")
                        :claims (open-blocks-claims blocks)
                        :layout (open-blocks-layout blocks))
      (make-open-blocks :doc (has-open-doc line)
                        :claims (has-open-claims line (open-blocks-claims blocks))
                        :layout (has-open-layout line (open-blocks-layout blocks)))))
