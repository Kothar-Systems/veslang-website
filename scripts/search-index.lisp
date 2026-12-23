;;;; Rates the rows of the search index against what somebody types.

(var kind-points (create page 5 section 2 module 3 call 0 error 0))
(var name-points 20)
(var most-hits 30)

(var fillers
     (new (*set (chain "a an and do does how i in is of on the to what where with" (split " ")))))

(var rows (list))

(defun spread-words (text)
  "Words stand between spaces, so \" str\" finds the start of a word and \" str \" all of it."
  (let ((plain (chain text
                      (to-lower-case)
                      (replace (regex "/[\\s(),;\"'“”‘’`{}[\\]]+/g") " "))))
    (chain (+ " " plain " ") (replace (regex "/[.:]+(?= )/g") ""))))

(defun read-row (values)
  (destructuring-bind (kind page title link text other-words) values
    (create kind kind
            page page
            title title
            link link
            text text
            title-words (spread-words (+ title " " (chain title (replace-all "::" " "))))
            other-words (spread-words other-words)
            page-words (spread-words page)
            text-words (spread-words text))))

(defun rate-word (row word)
  (let ((whole (+ " " word " "))
        (start (+ " " word)))
    (cond ((chain row other-words (includes whole)) 14)
          ((chain row title-words (includes whole)) 12)
          ((chain row title-words (includes start)) 8)
          ((chain row page-words (includes start)) 6)
          ((chain row other-words (includes start)) 4)
          ((chain row text-words (includes whole)) 2)
          ((chain row text-words (includes start)) 1)
          (t 0))))

(defun rate-row (row words query)
  "Gives 0 when the row lacks one of the words."
  (let ((points (chain words (map (lambda (word) (rate-word row word)))))
        (is-name (= (chain row title (to-lower-case)) query)))
    (if (chain points (includes 0))
        0
        (chain points (reduce (lambda (sum point) (+ sum point))
                              (+ (getprop kind-points (@ row kind))
                                 (if is-name name-points 0)))))))

(defun pick-words (query)
  (let* ((words (chain (spread-words query) (split " ") (filter *boolean)))
         (telling-words (chain words (filter (lambda (word)
                                               (not (chain fillers (has word))))))))
    (if (length telling-words)
        telling-words
        words)))

(defun find-rows (query words)
  (let ((name (chain query (to-lower-case))))
    (chain rows
           (map (lambda (row) (create row row points (rate-row row words name))))
           (filter (lambda (hit) (> (@ hit points) 0)))
           (sort (lambda (first second) (- (@ second points) (@ first points))))
           (slice 0 most-hits)
           (map (lambda (hit) (@ hit row))))))

(defun load-rows (address on-load)
  (let ((script (chain document (create-element "script"))))
    (setf (@ script src) address)

    (listen script "load" (lambda ()
                            (setf rows (chain window +ves_index+ (map read-row)))
                            (on-load)))

    (chain document head (append script))))

(defun is-loaded ()
  (> (length rows) 0))

(var search-index (create load-rows load-rows
                          pick-words pick-words
                          find-rows find-rows
                          is-loaded is-loaded))

(share search-index)
