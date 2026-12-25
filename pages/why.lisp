(:canvas :id "stars" :data-src "web/img/stars.bin" :aria-hidden "true")

(:main :id "main"
 (:section :class "lead scene"
  (picture "terzan" "Tens of thousands of stars crowd together in the star cluster Terzan 5")
  (:div :class "wrap"
   (:h1 "Why Ves")
   (:p
    "We wrote thirteen bugs in C, C++, Rust, Ada and Ves. The table has what each compiler did.
     Below it is "
    (:a :href "#motor" "the code")
    " of seven, and the other six are on the "
    (:a :href "index.html" "front page")
    ".")))

 (:section :class "room" :id "languages"
  (:div :class "wrap"
   (:div :class "intro"
    (:h2 "Thirteen bugs in five languages")
    (:p
     "We built each one, ran what a PC can run and wrote down who catches the bug. Blue is best,
      since the bug never gets past the build. \"Missed\" means that nothing stopped it and nothing
      warned us. The code and the script are "
     (:a :href "https://github.com/kothar-systems/veslang-website/tree/main/cases" "on GitHub")
     ". We chose the bugs, and Ves was made to stop all thirteen. It misses others, and "
     (:a :href "works.html" "What works")
     " names the wrong programs we know of that still build."))
   (verdicts "why")
   (:details :class "more"
    (:summary "How we ran them")
    (:p
     "GCC and G++ 14.2 with "
     (:code "-Wall")
     ", "
     (:code "-Wextra")
     " and "
     (:code "-Wconversion")
     ", Rust 1.100, GNAT 14 with its warnings on, all release builds, and "
     (version)
     " with "
     (:code "proof = Errors")
     ", which "
     (:code "ves new")
     " writes. We also ran the C through three checkers: GCC's "
     (:code "-fanalyzer")
     ", Clang's analyzer, and clang-tidy 19 with its bugprone, cert and misc checks. clang-tidy
      names the recursion, and they found none of the other twelve. We have no MISRA checker.
      Stricter settings catch more. "
     (:code "-Werror")
     " stops the warned C and C++. Overflow checks stop the Rust counter as it runs, and "
     (:code "-fhardened")
     " stops the C++ length. SPARK can check more of the Ada, and we haven't run it. C can have a
      type for each unit too, with a struct. The light needs a guard type in all four languages
      that clean it up. You have to mark the key "
     (:code "secret")
     "."))))

 (:section :class "room" :id "motor"
  (:div :class "wrap"
   (:div :class "intro"
    (:h2 "Two drivers on one pin")
    (:p
     "The motor and the lamp ended up on the same pin. C lets both of them write to it, so the
      lamp turns the motor off.")
    (:p :class "learn" (:a :href "guide/reactors.html" "Reactors in the guide")))
   (case "motor")))

 (:section :class "room" :id "brake"
  (:div :class "wrap"
   (:div :class "intro"
    (:h2 "A command nobody handled")
    (:p
     "Somebody added "
     (:code "BRAKE")
     " after the switch was written. The switch ignores it and the motor keeps its power.")
    (:p :class "learn" (:a :href "guide/branching.html" "Branching in the guide")))
   (case "brake")))

 (:section :class "room" :id "hits"
  (:div :class "wrap"
   (:div :class "intro"
    (:h2 "A count that goes missing")
    (:p
     "The interrupt fired between reading the count and clearing it. "
     (:code "volatile")
     " doesn't help. In Ves a "
     (:a :href "works.html#gap" "few forms")
     " of this still build.")
    (:p :class "learn" (:a :href "guide/reactors.html#raw-interrupts" "Interrupts in the guide")))
   (case "hits")))

 (:section :class "room" :id "brackets"
  (:div :class "wrap"
   (:div :class "intro"
    (:h2 "Recursion with no limit")
    (:p
     "Every bracket calls the function again and takes more stack. Whoever sends the message
      decides how much.")
    (:p :class "learn" (:a :href "guide/repetition.html#recursion" "Recursion in the guide")))
   (case "brackets")))

 (:section :class "room" :id "key"
  (:div :class "wrap"
   (:div :class "intro"
    (:h2 "A compare that leaks the key")
    (:p
     "It stops at the first wrong letter. Time it, and you can guess the key one letter at a
      time.")
    (:p :class "learn" (:a :href "guide/outside-data.html#secrets" "Secrets in the guide")))
   (case "key")))

 (:section :class "room" :id "flags"
  (:div :class "wrap"
   (:div :class "intro"
    (:h2 "Two operators in the wrong order")
    (:p "C does " (:code "0x80 != 0") " first and gets 1. Then it looks at the wrong bit.")
    (:p :class "learn" (:a :href "guide/operators.html" "Operators in the guide")))
   (case "flags")))

 (:section :class "room" :id "clamp"
  (:div :class "wrap"
   (:div :class "intro"
    (:h2 "C, C++ and assembly")
    (:p
     (:code "clamp")
     " keeps a motor inside a limit. Give it "
     (:code "-2147483648")
     " and the minus overflows. We left this bug in one of our own "
     (:a :href "results/pid.html" "benchmarks")
     ". GCC, G++ and the assembler said nothing.")
    (:p :class "learn"
     (:a :href "guide/numbers.html#every-result-has-a-range" "Ranges in the guide")))
   (:div :class "pair proof"
    (:div :class "tabs"
     (:input :type "radio" :name "bug" :id "bug-1" :checked t)
     (:label :for "bug-1" "C")
     (:input :type "radio" :name "bug" :id "bug-2")
     (:label :for "bug-2" "C++")
     (:input :type "radio" :name "bug" :id "bug-3")
     (:label :for "bug-3" "Assembly")
     (:div :class "pane" (c "clamp.c" :said "c"))
     (:div :class "pane" (cpp "clamp.cpp" :said "cpp"))
     (:div :class "pane" (asm "clamp.s" :said "asm")))
    (:div :class "tabs"
     (:span :class "tab" "Ves")
     (:div :class "pane open" (ves "clamp6.ves" :stop "V0501:4"))))))

 (:section :class "room" :id "watch"
  (:div :class "wrap"
   (:div :class "intro"
    (:h2 "A light left on")
    (:p
     "One early return, and the light stays on and empties the battery. C++, Rust and Ada can
      clean up too, with a guard type. In Ves the type itself says how it's given back.")
    (:p :class "learn"
     (:a :href "guide/memory.html#values-that-must-be-given-back" "Giving back in the guide")))
   (case "watch")))

 (:section :class "room" :id "elsewhere"
  (:div :class "wrap"
   (:div :class "intro"
    (:h2 "The same bugs elsewhere")
    (:p
     "Three numbers too big for their type, one index past the end, and one that nobody has
      explained."))
   (:table :class "rows same"
    (:tr (:th "Where") (:th "What happened") (:th "Ves"))
    (:tr
     (:td "Therac-25")
     (:td
      "A one byte counter hit 0 on every 256th pass, and a radiation machine skipped the check
       that its beam parts were in place ("
      (:a :href "https://web.mit.edu/6.033/2004/wwwdocs/papers/Therac_3.html"
       "Leveson and Turner")
      ").")
     (:td "Caught in the build"))
    (:tr
     (:td "Ariane 5")
     (:td
      "A number too big for 16 bits. The first one blew up about 40 seconds in ("
      (:a :href "https://esamultimedia.esa.int/docs/esa-x-1819eng.pdf" "inquiry board")
      ").")
     (:td "Caught in the build"))
    (:tr
     (:td "CrowdStrike")
     (:td
      "An update asked for input 21 of 20 ("
      (:a :href "https://crowdstrike.com/wp-content/uploads/2024/08/Channel-File-291-Incident-Root-Cause-Analysis-08.06.2024.pdf"
       "their report")
      "). About 8.5 million Windows computers went down ("
      (:a :href "https://blogs.microsoft.com/blog/2024/07/20/helping-our-customers-through-the-crowdstrike-outage/"
       "Microsoft")
      ").")
     (:td "Caught in the build"))
    (:tr
     (:td "Swiss railways")
     (:td
      "Axle counters could go back to 0 and report an empty line, so a rule barred trains with 256
       axles ("
      (:a :href "https://community.sbb.ch/d/13053-stimmt-es-dass-in-der-schweiz-keine-zuege-mit-genau-256-achsen-verkehren-duerfen"
       "SBB community")
      ").")
     (:td "A one byte count is caught in the build"))
    (:tr
     (:td "HPE drives")
     (:td
      "Some solid state drives died at 32,768 hours switched on ("
      (:a :href "https://www.hpe.com/us/en/services/sas-ssd-advisory.html" "HPE")
      "). They don't say why. A signed 16 bit number ends at 32,767.")
     (:td "A 16 bit count is caught in the build"))))))
