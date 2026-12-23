;;;; Closes the menu when its page is left, so going back finds the page and no open menu.

(defun close-menu ()
  (let ((menu (find-by-id "menu")))
    (when (@ menu hide-popover)
      (chain menu (hide-popover)))))

(listen window "pagehide" close-menu)
