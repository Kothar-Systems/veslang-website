;;;; Short forms for the scripts of the browser. The files in scripts/ are read in this package.

(defpackage #:ves-website/builder/browser/browser-forms
  (:use #:common-lisp #:parenscript)
  (:import-from #:ves-website/builder/common/files #:locate #:read-text)
  (:export #:add-class #:do-each #:find-by-id #:has-class #:listen #:make-watcher #:read-shader
           #:remove-class #:select #:select-all #:share #:toggle-class))

(in-package #:ves-website/builder/browser/browser-forms)

(defpsmacro find-by-id (name)
  `(chain document (get-element-by-id ,name)))

(defpsmacro select (selector &optional (root 'document))
  `(chain ,root (query-selector ,selector)))

(defpsmacro select-all (selector &optional (root 'document))
  `(chain *array (from (chain ,root (query-selector-all ,selector)))))

(defpsmacro add-class (element name)
  `(chain ,element class-list (add ,name)))

(defpsmacro remove-class (element name)
  `(chain ,element class-list (remove ,name)))

(defpsmacro toggle-class (element name is-wanted)
  `(chain ,element class-list (toggle ,name ,is-wanted)))

(defpsmacro has-class (element name)
  `(chain ,element class-list (contains ,name)))

(defpsmacro listen (target event handler &rest options)
  `(chain ,target (add-event-listener ,event ,handler ,@options)))

(defpsmacro do-each ((names list) &body body)
  "NAMES is a name for the item, or a list of one for the item and one for its place."
  `(chain ,list (for-each (lambda ,(if (listp names) names (list names)) ,@body))))

(defpsmacro make-watcher (handler &rest options)
  "Calls the handler for each element that comes into view or leaves it."
  `(new (*intersection-observer (lambda (entries) (chain entries (for-each ,handler)))
                                (create ,@options))))

(defpsmacro share (&rest names)
  "Lets the other scripts of the page use these."
  `(setf ,@(loop for name in names
                 append `((@ window ,name) ,name))))

(defpsmacro read-shader (name)
  (read-text (locate "scripts/shaders/" name)))
