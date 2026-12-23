;;;; Loads the page again when one of its pictures is gone, since the tab then holds an older page.

(var mark "renewed")

(defun reload-page (answer)
  (when (@ answer ok)
    (chain session-storage (set-item mark "yes"))
    (chain location (reload))))

(defun renew-page (event)
  (let ((is-picture (= (@ event target tag-name) "IMG"))
        (is-renewed (chain session-storage (get-item mark))))
    (when (and is-picture (not is-renewed))
      (chain (fetch (@ location href) (create cache "no-store"))
             (then reload-page)
             (catch (lambda () nil))))))

(listen window "error" renew-page t)
