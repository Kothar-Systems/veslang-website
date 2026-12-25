(:canvas :id "stars" :data-src "web/img/stars.bin" :aria-hidden "true")

(:main :id "main"
 (:section :class "hero"
  (:div :class "sky" :aria-hidden "true")
  (:div :class "wrap"
   (:h1 "The language for embedded systems")
   (:p
    "Rockets, planes, watches and laptops run firmware, and C lets the same bugs into all of it.
     Here are six of them, and what Ves does about each one.")
   (:p
    (version)
    " is a beta. Companies and other interested parties can sign up, read the source and try it on
     firmware of their own.")
   (:p :class "go"
    (:a :class "button" :href "beta.html" "Join the beta")
    " "
    (:a :href "guide/index.html" "Read the guide"))
   (:button :class "halt" :type "button" :hidden t "Stop the motion"))
  (by "saturn"))

 (:section :class "scene" :id "boeing787"
  (film "plane" "The wing of an airliner against the last light of the day")
  (:div :class "wrap ask"
   (:div
    (:h2 "A counter that runs out")
    (:p
     "In 2015 the "
     (:a :href "https://www.federalregister.gov/documents/2015/05/01/2015-10066/airworthiness-directives-the-boeing-company-airplanes"
      "FAA warned")
     " that a Boeing 787 left on for 248 days could lose all AC power when a counter overflowed.
      By our sum, that's a signed 32 bit count of hundredths of a second.")
    (:p :class "learn" (:a :href "guide/numbers.html" "Numbers in the guide")))
   (:p :class "reading"
    (:b :data-reading "ticks" :aria-hidden "true" "2,147,483,647")
    (:span (:span :class "unseen" "2,147,483,647 ") "hundredths of a second")))
  (:div :class "wrap after" (case "boeing787")))

 (:section :class "scene" :id "thruster"
  (globe "moon" "The Moon, turning")
  (:div :class "wrap ask"
   (:div
    (:h2 "A wait with no end")
    (:p
     "This program opens a thruster and waits for a sensor that never answers. The Moon probe
      Clementine lost its fuel in 1994 because its computer froze and its thrusters "
     (:a :href "https://ntrs.nasa.gov/api/citations/20070032801/downloads/20070032801.pdf"
      "fired on")
     ". The map on this Moon is Clementine's own.")
    (:p :class "learn"
     (:a :href "guide/repetition.html#waiting-on-hardware" "Waiting in the guide")))
   (:p :class "reading"
    (:b :data-reading "thrust" "11:00")
    (:span "minutes with the thrusters on")))
  (:div :class "wrap after" (case "thruster")))

 (:section :class "scene" :id "chip"
  (film "chip" "Light moving across the contacts of a small chip")
  (:div :class "wrap ask"
   (:div
    (:h2 "A buffer read too soon")
    (:p
     "DMA fills a buffer while the processor does something else. This C reads the last byte long
      before it has arrived, at 115,200 baud on a 168 MHz chip.")
    (:p :class "learn" (:a :href "guide/dma.html" "DMA in the guide")))
   (:p :class "reading" (:b :data-reading "cycles" "933,000") (:span "cycles too early")))
  (:div :class "wrap after" (case "chip")))

 (:section :class "scene" :id "orbiter"
  (globe "mars" "Mars, turning")
  (:div :class "wrap ask"
   (:div
    (:h2 "One file, two units")
    (:p
     "One program wrote pound seconds. The next one read newton seconds. That's how "
     (:a :href "https://llis.nasa.gov/llis_lib/pdf/1009464main1_0641-mr.pdf"
      "NASA lost Mars Climate Orbiter")
     ".")
    (:p :class "learn" (:a :href "guide/units.html" "Units in the guide")))
   (:p :class "reading" (:b "57 km") (:span "above Mars, NASA's estimate. The plan was 226 km")))
  (:div :class "wrap after" (case "orbiter")))

 (:section :class "scene" :id "server"
  (film "server" "Lights on a rack of servers")
  (:div :class "wrap ask"
   (:div
    (:h2 "A length nobody checked")
    (:p
     "You send 4 letters and say you sent 32. The server uses your 32 and sends back whatever came
      next in memory. That was "
     (:a :href "https://heartbleed.com/" "Heartbleed")
     ".")
    (:p :class "learn" (:a :href "guide/outside-data.html" "Outside data in the guide")))
   (:p :class "reading" (:b "64 KB") (:span "of the server's memory in one answer")))
  (:div :class "wrap after" (case "server")))

 (:section :class "scene" :id "flash"
  (picture "peacoq" "A black chip from JPL with bright lines that fan out from its middle")
  (:div :class "wrap ask"
   (:div
    (:h2 "A memory that wears out")
    (:p
     "Each write wears flash down a little. In 2021 Tesla "
     (:a :href "https://static.nhtsa.gov/odi/rcl/2021/RCLRPT-21V035-4682.PDF"
      "recalled these cars")
     ", because the flash in them wears out and takes the screen and the rear camera with it. Ves
      does the sum before the program runs.")
    (:p :class "learn" (:a :href "guide/journals.html" "Journals in the guide")))
   (:p :class "reading" (:b :data-reading "cars" "134,951") (:span "cars recalled")))
  (:div :class "wrap after" (case "flash")))

 (:section :class "room first" :id "knows"
  (:div :class "wrap"
   (:div :class "intro five-three"
    (:h2 "What the build knows")
    (:p
     "This rover slows down in front of a wall and stops 30 cm away. The numbers come from the
      build, before anything runs. Pick a tab to break the program."))
   (:div :class "five-three"
    (exhibit "rover")
    (:dl :class "facts"
     (:div
      (:dt "4,001")
      (:dd "distances tried in every build. Below 300 mm the power is 0 for each of them."))
     (:div
      (:dt "20 ms")
      (:dd "is the oldest a distance may be. An older one can't reach the wheels."))
     (:div
      (:dt (report "rover" "longest"))
      (:dd
       "cycles at most from a new distance to the wheels. "
       (:a :href "guide/proofs.html#how-the-build-counts-cycles" "How the build counts")
       ". We haven't timed it on a chip."))
     (:div
      (:dt (report "rover" "stack"))
      (:dd
       "bytes of stack at the worst moment, and "
       (report "rover" "flash")
       " bytes of flash."))))))

 (:section :class "room" :id "language"
  (:div :class "wrap"
   (:div :class "intro five-three"
    (:h2 "The language")
    (:p
     "You branch on "
     (:a :href "guide/branching.html" "patterns")
     ", a "
     (:a :href "guide/registers.html" "register")
     " is a type, and an "
     (:a :href "guide/cpu.html" "instruction")
     " is a function you call."))
   (:div :class "tabs" :role "group" :aria-label "Three programs"
    (:input :type "radio" :name "language" :id "language-1" :checked t)
    (:label :for "language-1" "Patterns")
    (:input :type "radio" :name "language" :id "language-2")
    (:label :for "language-2" "Registers")
    (:input :type "radio" :name "language" :id "language-3")
    (:label :for "language-3" "Instructions")
    (:div :class "pane pair beside"
     (shown "close" "patterns")
     (:dl :class "slips"
      (:dt "Leave out the last row")
      (:dd (slip "close" "missing"))
      (:dt "Match the same thing twice")
      (:dd (slip "close" "twice"))))
    (:div :class "pane pair beside"
     (shown "close" "registers" "1-26")
     (:dl :class "slips"
      (:dt "Read the number too early")
      (:dd (slip "close" "early"))
      (:dt "Switch it on twice")
      (:dd (slip "close" "again"))
      (:dt "Write a bit that's only for reading")
      (:dd (slip "close" "write"))))
    (:div :class "pane pair beside"
     (shown "close" "instructions" "1-15,21-24")
     (:dl :class "slips"
      (:dt "What the chip gets for " (:code "on every 1ms"))
      (:dd
       (machine "close" "instructions")
       (:p
        (machine-bytes "close" "instructions")
        " bytes. The addresses in "
        (:code "r7")
        ", "
        (:code "r8")
        " and "
        (:code "r9")
        " are set once, when the board starts.")))))))

 (:section :class "room" :id "get"
  (:div :class "wrap"
   (:h2 "What you get")
   (:ul :class "points"
    (:li
     (:h3 "Bugs stop at the build")
     (:p
      "C builds all thirteen of our test bugs. Ves refuses "
      (refused-count)
      ". "
      (:a :href "why.html#languages" "See the table")))
    (:li
     (:h3 "A report with every build")
     (:p
      "The size, the deepest stack and the longest time of every function. "
      (:a :href "guide/proofs.html#the-report" "Read one")))
    (:li
     (:h3 "Your C comes along")
     (:p
      "Link your C archives as they are, or let "
      (:code "ves translate")
      " write the C in Ves. It runs both and compares the answers. "
      (:a :href "guide/translate.html" "How to")))
    (:li
     (:h3 "One tool")
     (:p
      (compiler-mb)
      " MB with the whole library, and no LLVM, assembler, linker or libc. It builds twelve
       programs in "
      (build-ves)
      " s. "
      (:a :href "benchmarks.html#build" "Build times")))
    (:li
     (:h3 "The hard parts are written")
     (:p
      (:a :href "ecosystem.html#alph" "Boards that share work")
      ", "
      (:a :href "ecosystem.html#crypto" "crypto")
      ", "
      (:a :href "ecosystem.html#math" "exact math")
      " and controllers for "
      (:a :href "guide/motion.html" "drones and motors")
      " come with it."))
    (:li
     (:h3 "About as fast as C")
     (:p
      "On a PC, Ves takes "
      (time-mean "C" "GCC -O2")
      " time for twelve firmware jobs than GCC at "
      (:code "-O2")
      ", on average. Rust is still faster. "
      (:a :href "benchmarks.html#speed" "All seven builds"))))))

 (:section :class "room" :id "state"
  (:div :class "wrap"
   (:div :class "intro over-thirds"
    (:h2 "Where it's at")
    (:p
     (:a :href "https://github.com/Kothar-Systems" "Kothar Systems")
     " makes Ves. It's a beta, and the language still changes before version 1.0. "
     (:a :href "works.html" "What works")
     " has every part and how we checked it, and you can "
     (:a :href "https://github.com/Kothar-Systems/veslang-website/issues" "ask us on GitHub")
     "."))
   (:div :class "thirds"
    (:div
     (:h3 "Works now")
     (:ul
      (:li "The compiler, written in Ves, builds itself")
      (:li "Linux on x86-64, Arm and RISC-V")
      (:li "Programs for the Feather, Pico and Pico 2")
      (:li "Tests, a debugger and an editor server")))
    (:div
     (:h3 "Not yet")
     (:ul
      (:li "A public download. Companies " (:a :href "beta.html" "sign up for the beta"))
      (:li "A run on a physical board")
      (:li "An audit or a certificate from outside")
      (:li "Programs " (:a :href "benchmarks.html#size" "as small as C's"))))
    (:div
     (:h3 "Next")
     (:ul
      (:li "A physical Pico 2, then a Feather")
      (:li "More drivers")
      (:li (:a :href "targets.html#next" "More chips") ", the ESP32-C6 first"))))))

 (:section :class "room" :id "closer"
  (:div :class "wrap doors"
   (:div
    (:h2 "The technical side")
    (:ul
     (:li
      (:a :href "benchmarks.html" "Benchmarks")
      (:span "Speed and size beside C, C++, Rust and Ada"))
     (:li (:a :href "ecosystem.html" "Ecosystem") (:span "The standard library and the tools"))
     (:li
      (:a :href "targets.html" "Targets")
      (:span "The chips and boards, and what ran on each"))
     (:li (:a :href "works.html" "What works") (:span "Every part, its test and what's missing"))))
   (:div
    (:h2 "For your team")
    (:ul
     (:li
      (:a :href "beta.html" "Join the beta")
      (:span "What your company gets, and how to sign up"))
     (:li (:a :href "guide/install.html" "Install") (:span "One file, and what it changes"))
     (:li (:a :href "guide/index.html" "Guide") (:span "From a first LED to a proven deadline"))
     (:li
      (:a :href "guide/best.html" "Best features")
      (:span "The code, and what the build says"))
     (:li
      (:a :href "guide/start.html" "The first ten minutes")
      (:span "From an empty folder to a light on a board"))
     (:li (:a :href "why.html" "Why Ves") (:span "Thirteen bugs beside C, C++, Rust and Ada")))))))
