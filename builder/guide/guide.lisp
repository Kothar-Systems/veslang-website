;;;; The pages of the guide.

(defpackage #:ves-website/builder/guide/guide
  (:use #:common-lisp)
  (:import-from #:parenscript #:@ #:chain #:ps)
  (:import-from #:ves-website/builder/common/files #:locate #:write-text)
  (:import-from #:ves-website/builder/common/texts #:join-lines)
  (:import-from #:ves-website/builder/frame/frame #:frame-page)
  (:import-from #:ves-website/builder/guide/chapter
                #:chapter-about #:chapter-body #:chapter-name #:chapter-sections #:chapter-title)
  (:import-from #:ves-website/builder/html/forms #:render)
  (:import-from #:ves-website/builder/html/html #:element #:mark-code)
  (:export #:list-chapters #:write-guide))

(in-package #:ves-website/builder/guide/guide)

(defparameter *scripts*
  '("search_index" "search_list" "side_search" "guide_contents" "guide_tables" "copy"))

;; Runs before the page is drawn, so the contents never fold in front of the reader.
(defparameter *fold-contents*
  (ps (setf (@ (chain document (query-selector ".toc")) open)
            (not (@ (match-media "(max-width: 1000px)") matches)))))

(defun name-page (chapter)
  (uiop:strcat (chapter-name chapter) ".html"))

(defun list-section-links (chapter)
  (list (string #\Newline)
        (element "ul" nil
                 (loop for (anchor . title) in (chapter-sections chapter)
                       collect (element "li" nil
                                        (element "a" (list :href (uiop:strcat "#" anchor))
                                                 title))))))

(defun make-contents-item (chapter current)
  "The link to a chapter, with its sections under it where the reader is in it."
  (let ((is-current (eq chapter current))
        (has-sections (and (chapter-sections chapter)
                           (string/= (chapter-name chapter) "errors"))))
    (element "li" nil
             (element "a"
                      (list :href (name-page chapter) :aria-current (and is-current "page"))
                      (chapter-title chapter))
             (and is-current has-sections (list-section-links chapter)))))

(defun make-contents (groups current)
  "Every group of the guide, with only the one open that the reader is in."
  (join-lines
   (loop for (title . chapters) in groups
         for items = (mapcar (lambda (chapter) (make-contents-item chapter current)) chapters)
         collect (element "details" (list :open (and (member current chapters) t))
                          (element "summary" nil title)
                          (string #\Newline)
                          (element "ul" nil (join-lines items))))))

(defun make-turn-link (kind label chapter)
  "The way to a chapter beside this one. The first and the last chapter lack one."
  (if chapter
      (element "a" (list :class kind :href (name-page chapter))
               (element "span" nil label)
               (chapter-title chapter))
      "<span></span>"))

(defparameter *lens*
  `(:svg :|viewBox| "0 0 18 18" :aria-hidden "true"
    (:path :d ,(uiop:strcat "M12.5 12.5L17 17M7.5 14a6.5 6.5 0 1 1 0-13 "
                            "6.5 6.5 0 0 1 0 13z"))))

(defparameter *side-field*
  `(:div :class "seek"
    (:label
     ,*lens*
     (:input :id "side-find" :type "search" :placeholder "Search titles, calls, errors"
             :autocomplete "off" :spellcheck "false" :aria-label "Search the guide"))))

(defun make-guide-body (groups chapter previous-chapter next-chapter)
  (render
   `(:div :class "book wrap"
     (:aside :class "side"
      ,*side-field*
      (:ol :id "side-found")
      (:details :class "toc" :open t
       (:summary "Contents")
       (:nav :aria-label "Guide" (:raw ,(make-contents groups chapter))))
      (:script (:raw ,*fold-contents*)))
     (:main :id "main"
      (:h1 (:raw ,(chapter-title chapter)))
      (:p :class "about" (:raw ,(mark-code (chapter-about chapter))))
      (:raw ,(chapter-body chapter))
      (:nav :class "turn" :aria-label "Chapters"
       (:raw ,(make-turn-link "prev" "Previous" previous-chapter))
       (:raw ,(make-turn-link "next" "Next" next-chapter)))))))

(defun list-chapters (groups)
  (loop for (nil . chapters) in groups
        append chapters))

(defun write-guide (groups)
  (loop with chapters = (list-chapters groups)
        for chapter in chapters
        for previous-chapter in (cons nil chapters)
        for next-chapter in (append (rest chapters) '(nil))
        for body = (make-guide-body groups chapter previous-chapter next-chapter)
        do (write-text (locate "guide/" (name-page chapter))
                       (frame-page body
                                   :title (format nil "~a, Ves guide" (chapter-title chapter))
                                   :kind "guide"
                                   :menu-name "guide"
                                   :path-to-root "../"
                                   :about (chapter-about chapter)
                                   :scripts *scripts*))))
