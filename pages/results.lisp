(:main :id "main" :class "wrap plain"
 (:p :class "back" (:a :href "benchmarks.html" "Benchmarks"))
 (:h1 "Every result")
 (:p :class "about"
  "Twelve programs, five languages, five platforms. Type what you're looking for, such as "
  (:b "rust sha-256 cortex-m4")
  ", or pick from the lists. Pick two or more languages to compare them.")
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
  (:fieldset :id "languages"
   (:legend "Languages")
   (:label (:input :type "checkbox" :value "Ves") "Ves")
   (:label (:input :type "checkbox" :value "C") "C")
   (:label (:input :type "checkbox" :value "C++") "C++")
   (:label (:input :type "checkbox" :value "Rust") "Rust")
   (:label (:input :type "checkbox" :value "Ada") "Ada")))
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
     (:th :class "num" (:button :type "button" :data-key "work" "Instructions"))
     (:th :class "num" (:button :type "button" :data-key "times" "Beside the best"))))
   (:tbody)))
 (:p (:button :type "button" :id "more" :class "button" "Show more"))
 (:p :class "say"
  "Size is the whole image. Instructions are those of one round. \"Beside the best\" says how many
   more a build takes than the one with the fewest, for the same program on the same platform."))
