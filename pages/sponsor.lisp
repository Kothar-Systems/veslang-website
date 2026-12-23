(:canvas :id "stars" :data-src "web/img/stars.bin" :aria-hidden "true")

(:main :id "main"
 (:section :class "lead scene"
  (:div :class "film globe"
   (:canvas :id "mars" :data-big "web/img/mars-map-4096.avif"
            :data-small "web/img/mars-map-2048.avif" :role "img" :aria-label "Mars, turning")
   (by "mars"))
  (:div :class "wrap"
   (:h1 "Sponsor Ves")
   (:p
    "Ves is for everything with a chip in it, from a watch to a drone on Mars. We need boards to
     test on, and time to work on the compiler.")
   (:button :class "halt" :type "button" :hidden t "Stop the motion")))

 (:div :class "wrap plain"
  (:p
   "You'll be able to sponsor us on GitHub. It isn't open yet. We'll put the link here when it is.
    If you'd like to help before then, "
   (:a :href "https://github.com/Kothar-Systems/veslang-website/issues" "write to us on GitHub")
   ".")

  (:h2 :id "boards" "Boards")
  (:p
   "Version 6 builds for two boards: the Raspberry Pi Pico 2 and the Adafruit Feather STM32F405
    Express. We test on emulators and simulators, and nobody has run a program on a physical board
    yet.")
  (:p
   "Our first compiler also writes images for the Raspberry Pi Pico, the ESP32-C3 and the
    ESP32-C6. Nobody has run those either.")

  (:h2 :id "next" "What comes next")
  (:ol
   (:li "A program on a physical Pico 2, then on a Feather.")
   (:li "Drivers for both.")
   (:li "The ESP32-C6 in version 6.")
   (:li "Deadlines on more chips than the STM32F405.")
   (:li "Debugging on the board.")
   (:li
    "More "
    (:a :href "targets.html#planned" "architectures")
    ": Xtensa for the ESP32, AURIX, Renesas, MSP430 and the smallest 8 bit chips."))

  (:h2 :id "done" "What works today")
  (:ul
   (:li
    "The version 6 compiler. It's written in Ves and builds itself, byte for byte. "
    (:a :href "works.html" "What works")
    " lists each part and how we checked it.")
   (:li "Programs for Linux on x86-64, Arm and RISC-V, with no LLVM, assembler, linker or libc.")
   (:li "Our first compiler, with images for " (:a :href "targets.html" "32 targets") ".")
   (:li
    (:a :href "benchmarks.html" "Benchmarks")
    " against C, C++, Rust and Ada, including the ones we lose."))))
