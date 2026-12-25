;;;; The list of every benchmark result, with its filters and its order.

(var rows-at-first 60)
(var rows-per-click 200)
(var columns (list "Program" "Platform" "Language" "Build" "Size" "Instructions" "Beside the best"))

;; Each is a field of a row and the id of the menu that filters by it.
(var filter-names (list "program" "platform"))

(var results (@ window +ves_results+))
(var body (select "#index tbody"))
(var counter (find-by-id "count"))
(var more-button (find-by-id "more"))
(var search (find-by-id "search"))
(var language-boxes (chain *array (from (select-all "#languages input"))))
(var head-buttons (select-all "#index th button"))
(var state (create shown rows-at-first sort-key "program" is-rising t))

(defun read-row (values)
  (destructuring-bind (program-place platform-place kind-place bytes work times-best) values
    (let* ((job (aref (@ results jobs) program-place))
           (platform (aref (@ results platforms) platform-place))
           (kind (aref (@ results kinds) kind-place))
           (words (chain job (concat platform kind))))
      (create program (aref job 0)
              program-title (aref job 1)
              platform (aref platform 0)
              platform-title (aref platform 1)
              language (aref kind 0)
              build (aref kind 1)
              bytes bytes
              work work
              times-best times-best
              order (+ (* program-place 100) platform-place)
              text (chain words (join " ") (to-lower-case))))))

(var rows (chain results rows (map read-row)))

(defun fill-filter (name options)
  (do-each (option options)
    (destructuring-bind (value text) option
      (chain (find-by-id name) (append (new (*option text value)))))))

(defun is-picked (row name)
  (let ((wanted (@ (find-by-id name) value)))
    (or (not wanted)
        (= (getprop row name) wanted))))

(defun list-picked-languages ()
  (chain language-boxes
         (filter (lambda (box) (@ box checked)))
         (map (lambda (box) (@ box value)))))

(defun has-picked-language (row languages)
  "No language picked means all of them."
  (or (= (length languages) 0)
      (chain languages (includes (@ row language)))))

(defun matches-filters (row words languages)
  (and (has-picked-language row languages)
       (chain filter-names (every (lambda (name) (is-picked row name))))
       (chain words (every (lambda (word) (chain row text (includes word)))))))

(defun read-sort-value (row)
  (case (@ state sort-key)
    ("program" (@ row order))
    ("platform" (@ row platform-title))
    ("language" (+ (@ row language) (@ row build)))
    ("bytes" (@ row bytes))
    ("work" (or (@ row work) *infinity))
    ("times" (or (@ row times-best) *infinity))))

(defun is-ves (row)
  (= (@ row language) "Ves"))

(defun compare-ties (first second)
  (or (- (@ first order) (@ second order))
      (- (*number (is-ves second)) (*number (is-ves first)))
      (- (@ first work) (@ second work))))

(defun compare-rows (first second)
  (let ((first-value (read-sort-value first))
        (second-value (read-sort-value second))
        (direction (if (@ state is-rising) 1 -1)))
    (cond ((= first-value second-value) (compare-ties first second))
          ((< first-value second-value) (- direction))
          (t direction))))

(defun format-number (number)
  (chain number (to-locale-string "en")))

(defun format-work (row)
  (if (@ row work)
      (format-number (@ row work))
      ""))

(defun format-times (row)
  (let ((times (@ row times-best)))
    (cond ((not times) "")
          ((= times 1) "fewest")
          (t (+ (format-number (chain *math (round (* (- times 1) 100)))) " % more")))))

(defun make-program-link (row)
  (let ((link (chain document (create-element "a"))))
    (setf (@ link href) (+ "results/" (@ row program) ".html")
          (@ link text-content) (@ row program-title))

    link))

(defun list-cells (row)
  "Pairs of what a cell holds and its class."
  (list (list (make-program-link row) "")
        (list (@ row platform-title) "")
        (list (@ row language) "")
        (list (@ row build) "mode")
        (list (+ (format-number (@ row bytes)) " bytes") "num")
        (list (format-work row) "num")
        (list (format-times row) "num")))

(defun make-table-row (row)
  (let ((line (chain document (create-element "tr"))))
    (do-each ((contents place) (list-cells row))
      (let ((cell (chain line (insert-cell))))
        (setf (@ cell dataset in) (aref columns place)
              (@ cell class-name) (aref contents 1))

        (chain cell (append (aref contents 0)))))

    (toggle-class line "ves" (is-ves row))

    line))

(defun name-order (button)
  (cond ((/= (@ button dataset key) (@ state sort-key)) "none")
        ((@ state is-rising) "ascending")
        (t "descending")))

(defun mark-sorted-column ()
  (do-each (button head-buttons)
    (chain button parent-node (set-attribute "aria-sort" (name-order button)))))

(defun read-search-words ()
  (chain search value (to-lower-case) (split (regex "/\\s+/")) (filter *boolean)))

(defun find-hits ()
  (let ((words (read-search-words))
        (languages (list-picked-languages)))
    (chain rows
           (filter (lambda (row) (matches-filters row words languages)))
           (sort compare-rows))))

(defun show-rows ()
  (let ((hits (find-hits))
        (page (chain document (create-document-fragment))))
    (do-each (row (chain hits (slice 0 (@ state shown))))
      (chain page (append (make-table-row row))))

    (chain body (replace-children page))

    (setf (@ counter text-content)
          (+ (format-number (length hits)) (if (= (length hits) 1) " result" " results"))
          (@ more-button hidden)
          (<= (length hits) (@ state shown)))

    (mark-sorted-column)))

(defun save-filters ()
  (let ((query (new (|URLSearchParams|))))
    (when (@ search value)
      (chain query (set "q" (@ search value))))

    (do-each (name filter-names)
      (let ((wanted (@ (find-by-id name) value)))
        (when wanted
          (chain query (set name wanted)))))

    (do-each (language (list-picked-languages))
      (chain query (append "language" language)))

    (let ((text (chain query (to-string))))
      (chain history (replace-state nil "" (+ (@ location pathname)
                                              (if text (+ "?" text) "")))))))

(defun restore-filters ()
  (let ((query (new (|URLSearchParams| (@ location search)))))
    (setf (@ search value) (or (chain query (get "q")) ""))

    (do-each (name filter-names)
      (setf (@ (find-by-id name) value) (or (chain query (get name)) "")))

    (let ((languages (chain query (get-all "language"))))
      (do-each (box language-boxes)
        (setf (@ box checked) (chain languages (includes (@ box value))))))))

(defun apply-filters ()
  (setf (@ state shown) rows-at-first)

  (show-rows)
  (save-filters))

(defun sort-by (key)
  (setf (@ state is-rising) (if (= (@ state sort-key) key) (not (@ state is-rising)) t)
        (@ state sort-key) key)

  (show-rows))

(defun show-more ()
  (incf (@ state shown) rows-per-click)

  (show-rows))

(fill-filter "program" (@ results jobs))
(fill-filter "platform" (@ results platforms))
(restore-filters)

(listen search "input" apply-filters)
(listen more-button "click" show-more)

(do-each (name filter-names)
  (listen (find-by-id name) "change" apply-filters))

(do-each (box language-boxes)
  (listen box "change" apply-filters))

(do-each (button head-buttons)
  (listen button "click" (lambda () (sort-by (@ button dataset key)))))

(show-rows)
