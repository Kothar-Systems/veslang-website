(:main :id "main"
 (:section :class "lead scene"
  (film "chip" "Light moving across the contacts of a small chip")
  (:div :class "wrap"
   (:h1 (target-count) " targets, " (target-count-six) " on version 6")
   (:p
    "Version 6 is the Ves of today. Our first compiler built for all "
    (target-count)
    ", and we're moving them over one at a time. No version 6 program has run on a physical board
     yet.")
   (:button :class "halt" :type "button" :hidden t "Stop the motion")))

 (:div :class "wrap plain"
  (all-targets)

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
     " for the Adafruit Feather STM32F405 Express, "
     (:code "Pico2")
     " for the Raspberry Pi Pico 2, and "
     (:code "QemuVirt")
     " and "
     (:code "QemuVirt64")
     " for the RISC-V machine "
     (:code "virt")
     " of QEMU. "
     (:a :href "guide/boards.html" "Chips and boards")
     " says how to name your own wiring.")
    (:p
     "The first Raspberry Pi Pico doesn't work yet, because version 6 has no code for the
      Cortex-M0+ in its RP2040. We've begun that work, and it has no date."))
   (ves "build.ves" :title "build.ves" :mark "6"))

  (planned-targets)

  (:section :class "split"
   (:h2 :id "hosts" "Where the compiler runs")
   (:p
    "On 64 bit Linux on x86-64, Arm and RISC-V. It needs no LLVM, assembler, linker or libc. We
     ran it on all three, Arm and RISC-V in an emulator, and it wrote the same bytes."))))
