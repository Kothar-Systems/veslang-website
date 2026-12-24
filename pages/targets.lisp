(:main :id "main"
 (:section :class "lead scene"
  (film "chip" "Light moving across the contacts of a small chip")
  (:div :class "wrap"
   (:h1 (today-count) " targets today")
   (:p
    (version)
    " builds for three boards, for Linux on x86, Arm and RISC-V, and for RISC-V with no operating
     system. No program has run on a physical board yet.")
   (:p :class "go"
    (:a :href "#boards" "Find your board")
    (:a :href "#next" "What comes next"))
   (:button :class "halt" :type "button" :hidden t "Stop the motion")))

 (:div :class "wrap plain"
  (:h2 :id "today" "Works today")
  (today-targets)

  (:h2 :id "first-run" "The first run on a board")
  (:p
   "A first run can still show a clock that's set wrong or a wire that's too slow. Our tests of the
    STM32F405 can't reach its pins or its DMA.")
  (:p
   "RISC-V with no operating system runs on a virtual machine. The first RISC-V chip we add is the
    ESP32-C6.")

  (:h2 :id "boards" "Find your board")
  (:p "Look for its processor.")
  (:table :class "rows"
   (:thead
    (:tr (:th :scope "col" "Processor") (:th :scope "col" "Boards") (:th :scope "col" "Ves today")))
   (:tbody
    (:tr
     (:td "Cortex-M4")
     (:td "nRF52840 DK, micro:bit v2, Arduino UNO R4, STM32F411 Black Pill")
     (:td
      "Write "
      (:code "target = CortexM4")
      " and name the registers yourself, as in "
      (:a :href "guide/boards.html#a-chip-with-no-chip-module" "A chip with no chip module")
      "."))
    (:tr
     (:td "Cortex-M33")
     (:td "nRF5340 DK, Nucleo-U575ZI-Q")
     (:td "Not yet. The Pico 2 is the only board with this core that works."))
    (:tr
     (:td "Cortex-M0, Cortex-M0+")
     (:td "Arduino Zero, Nucleo-G071RB")
     (:td
      "Write "
      (:code "target = CortexM0")
      " and name the registers yourself, in the same way."))
    (:tr
     (:td "Cortex-M3, Cortex-M7")
     (:td "STM32F103 Blue Pill, Arduino Due, Teensy 4.1")
     (:td "Not yet."))
    (:tr
     (:td "Cortex-A53, A72, A76")
     (:td "Raspberry Pi 3, 4 and 5")
     (:td "Programs for 64 bit Linux build. Without an operating system, not yet."))
    (:tr
     (:td "RISC-V, 32 bit")
     (:td "ESP32-C6, ESP32-C3")
     (:td "Not yet. The ESP32-C6 is the next chip we add."))
    (:tr
     (:td "Xtensa")
     (:td "ESP32, ESP32-S3")
     (:td "Not yet. It's " (:a :href "#planned" "planned") "."))
    (:tr
     (:td "AVR")
     (:td "Arduino Uno, Mega and Nano")
     (:td "Not yet. Our first compiler built for the Uno and the Mega."))))

  (:section :class "split" :id "board"
   (:div
    (:h2 "Picking a board")
    (:p
     (:code "build.ves")
     " picks the board, and code reaches it as "
     (:code "Board")
     ". A program that uses "
     (:code "Board::led")
     " builds for every board that names a "
     (:code "led")
     ".")
    (:p
     "The library has "
     (:code "FeatherF405")
     ", "
     (:code "Pico2")
     " and "
     (:code "Pico")
     ". "
     (:a :href "guide/boards.html" "Chips and boards")
     " says how to name your own wiring."))
   (ves "build.ves" :title "build.ves" :mark "6"))

  (:h2 :id "next" "What comes next")
  (:p
   "Our first compiler built for these, and "
   (version)
   " can't yet. The ESP32-C6 comes first, then the ESP32-C3.")
  (coming-targets)

  (planned-targets)

  (:section :class "split"
   (:h2 :id "hosts" "Where the compiler runs")
   (:p
    "On 64 bit Linux on x86-64, Arm and RISC-V. It needs no LLVM, assembler, linker or libc. It
     writes the same bytes on all three."))))
