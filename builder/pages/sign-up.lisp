;;;; The button that starts an email to sign up for the beta.

(defpackage #:ves-website/builder/pages/sign-up
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/html/html #:element #:escape-quoted)
  (:export #:make-sign-up-button))

(in-package #:ves-website/builder/pages/sign-up)

(defparameter *address* "Kothar-Systems@pm.me")
(defparameter *subject* "Beta of Ves")

(defparameter *questions*
  '("Company or organisation" "Website" "What you want to build" "Chips or boards"
    "GitHub accounts to invite"))

(defun encode-character (character)
  (if (and (alphanumericp character) (< (char-code character) 128))
      (string character)
      (format nil "%~2,'0X" (char-code character))))

(defun encode-text (text)
  "Percent encoding. The text may hold ASCII only."
  (format nil "~{~a~}" (map 'list #'encode-character text)))

(defun make-email-link ()
  (format nil "mailto:~a?subject=~a&body=~{~a%3A%0D%0A~}"
          *address*
          (encode-text *subject*)
          (mapcar #'encode-text *questions*)))

(defun make-sign-up-button ()
  (element "a"
           (list :class "button" :href (escape-quoted (make-email-link)))
           "Sign up by email"))
