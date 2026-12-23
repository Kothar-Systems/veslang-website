;;;; A button on each listing that copies its text.

(defun read-line-text (line)
  (chain line text-content (replace (regex "/\\n$/") "")))

(defun read-listing (listing)
  (let ((lines (select-all ":scope > pre .ln" listing)))
    (+ (chain lines (map read-line-text) (join #\Newline)) #\Newline)))

(defun confirm-copy (button)
  (setf (@ button text-content) "Copied")

  (set-timeout (lambda () (setf (@ button text-content) "Copy")) 1500))

(defun copy-listing (button listing)
  (chain navigator
         clipboard
         (write-text (read-listing listing))
         (then (lambda () (confirm-copy button)))))

(defun add-button (listing)
  (let ((button (chain document (create-element "button"))))
    (setf (@ button type) "button"
          (@ button class-name) "copy"
          (@ button text-content) "Copy")

    (listen button "click" (lambda () (copy-listing button listing)))
    (chain listing (append button))))

(when (@ navigator clipboard)
  (do-each (listing (select-all "figure.code:not(.output)"))
    (add-button listing)))
