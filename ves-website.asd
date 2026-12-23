;;;; The system of the website. Each Lisp file is a package named after its path, and names the
;;;; libraries that it needs. Those here are enough to write the pages.

(asdf:defsystem "ves-website"
  :description "Writes and checks the website of Ves, and runs its benchmarks."
  :class :package-inferred-system
  :depends-on ("cl-ppcre" "com.inuoe.jzon" "lass" "parenscript" "sha1" "ves-website/builder/main"))
