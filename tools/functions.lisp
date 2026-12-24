;;;; Writes data/functions.json from the library documents. The word is the docs folder of the
;;;; compiler.

(defpackage #:ves-website/tools/functions
  (:use #:common-lisp)
  (:import-from #:ves-website/builder/common/files #:locate)
  (:import-from #:ves-website/builder/common/json #:field #:make-object #:write-json)
  (:import-from #:ves-website/tools/library/documents #:read-document)
  (:export #:main))

(in-package #:ves-website/tools/functions)

;; Each source is a file and its chapters. One without chapters is read as a whole.
(defstruct book
  slug title about (prefix "") (head "###") sources)

(defparameter *books*
  (list (make-book :slug "calls-basics"
                   :title "Basic calls"
                   :about "Text, lists, time, memory, control and patterns in text."
                   :sources '(("library.md" "On every target" "Text, lists and queues"
                               "Readings, control and dates")
                              ("pattern.md")))
        (make-book :slug "calls-math"
                   :title "Math calls"
                   :about "Numbers, numbers as text and random numbers."
                   :sources '(("library.md" "Numbers" "Numbers and text" "Random numbers")))
        (make-book :slug "calls-signals"
                   :title "Signal and data calls"
                   :about "Signals, encodings, Modbus and telemetry."
                   :sources '(("library.md" "Signals" "Encodings and Modbus") ("telemetry.md")))
        (make-book :slug "calls-chips"
                   :title "Chip calls"
                   :about (uiop:strcat "Pins, buses, DMA, sensors, files on a card, satellite "
                                       "receivers, ovens, Linux and single instructions.")
                   :sources '(("library.md" "On a chip" "The STM32F405" "The RP2350" "The RP2040"
                               "The RP2350 and the RP2040" "Sensors" "Files on a card"
                               "A Linux process" "Instructions")
                              ("nmea.md") ("appliance.md")))
        (make-book :slug "calls-motion"
                   :title "Motion calls"
                   :about "Drones, radios, motors, lidars, sensors of motion and rockets."
                   :sources '(("flight.md") ("radio_control.md") ("motor.md") ("lidar.md")
                              ("sensor.md") ("rocket.md")))
        (make-book :slug "calls-kernels"
                   :title "Kernel calls"
                   :about "Disks, pages of memory, programs of users and what the firmware tells."
                   :sources '(("library.md" "Storage and pages of a kernel")))
        (make-book :slug "calls-crypto"
                   :title "Crypto calls"
                   :about "Each module of the crypto library."
                   :prefix "Crypto::"
                   :head "##"
                   :sources '(("crypto_reference.md")))
        (make-book :slug "calls-alph"
                   :title "Link and Alph calls"
                   :about "Links between boards, shared work, commands and restarts."
                   :sources '(("alph.md") ("link.md") ("readings.md")))
        (make-book :slug "calls-network"
                   :title "Network calls"
                   :about "Network cards, IP, TCP, MQTT, web pages and TLS."
                   :sources '(("net.md") ("mqtt.md") ("http.md") ("tls.md")))))

(defun add-prefix (prefix module)
  (setf (gethash "name" module) (uiop:strcat prefix (field module "name")))

  module)

(defun read-book-modules (folder book)
  (loop for (file . titles) in (book-sources book)
        for path = (merge-pathnames file folder)
        append (loop for module in (read-document path titles (book-head book))
                     collect (add-prefix (book-prefix book) module))))

(defun read-book (folder book)
  (make-object "slug" (book-slug book)
               "title" (book-title book)
               "about" (book-about book)
               "modules" (read-book-modules folder book)))

(defun print-book (book)
  (let ((modules (field book "modules")))
    (format t "~a: ~d modules, ~d calls~%"
            (field book "title")
            (length modules)
            (loop for module in modules
                  sum (length (field module "entries"))))))

(defun main (words)
  (let* ((folder (uiop:ensure-directory-pathname (first words)))
         (books (mapcar (lambda (book) (read-book folder book)) *books*)))
    (mapc #'print-book books)
    (write-json (locate "data/functions.json") books)

    t))
