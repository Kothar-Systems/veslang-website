;;;; Opens the contents beside a chapter on a wide screen and scrolls to the reader's place.

(var contents (select ".toc"))
(var column (select ".side"))
(var current-link (select ".toc a[aria-current=\"page\"]"))
(var narrow (match-media "(max-width: 1000px)"))

(defun place-contents ()
  (setf (@ contents open) (not (@ narrow matches)))

  (when (and current-link (@ contents open))
    (setf (@ column scroll-top)
          (- (@ current-link offset-top) (/ (@ column client-height) 3)))))

(defun close-contents (event)
  (when (and (= (@ event key) "Escape") (@ narrow matches) (@ contents open))
    (setf (@ contents open) false)
    (chain (select "summary" contents) (focus))))

(listen narrow "change" place-contents)
(listen contents "keydown" close-contents)

(place-contents)
