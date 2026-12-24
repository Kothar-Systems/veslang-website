(:main :id "main" :class "wrap plain"
 (:p :class "back" (:a :href "benchmarks.html" "Benchmarks"))
 (:h1 "Every result")
 (:p :class "about"
  "Twelve programs, five languages, 19 platforms. Type what you're looking for, such as "
  (:b "rust sha-256 cortex-m4")
  ", or pick from the lists.")
 (:div :class "filters"
  (:div :class "wide-field"
   (:label :for "search" "Search")
   (:input :id "search" :type "search" :autocomplete "off" :spellcheck "false"))
  (:div
   (:label :for "program" "Program")
   (:select :id "program" (:option :value "" "All programs")))
  (:div
   (:label :for "platform" "Platform")
   (:select :id "platform" (:option :value "" "All platforms")))
  (:div
   (:label :for "language" "Language")
   (:select :id "language" (:option :value "" "All languages"))))
 (:p :id "count" :aria-live "polite")
 (:div :class "scroll"
  (:table :id "index"
   (:thead
    (:tr
     (:th (:button :type "button" :data-key "program" "Program"))
     (:th (:button :type "button" :data-key "platform" "Platform"))
     (:th (:button :type "button" :data-key "language" "Language"))
     (:th "Build")
     (:th :class "num" (:button :type "button" :data-key "bytes" "Size"))
     (:th :class "num" (:button :type "button" :data-key "work" "Work"))
     (:th :class "num" (:button :type "button" :data-key "times" "Vs the best"))))
   (:tbody)))
 (:p (:button :type "button" :id "more" :class "button" "Show more"))
 (:p :class "say"
  "Size is the whole image. Work is the instructions (instr.) in one round, or clock cycles on the
   Arduinos. \"Vs the best\" is how many times the work of the fastest build of the same program
   on the same platform. The four Linux platforms for Arm and RISC-V have sizes only. Their work
   stands under the boards with the same instruction set."))
