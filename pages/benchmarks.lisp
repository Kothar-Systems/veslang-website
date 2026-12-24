(:canvas :id "stars" :data-src "web/img/stars.bin" :aria-hidden "true")

(:main :id "main" :class "wrap plain"
 (:h1 "Benchmarks")
 (:p :class "about"
  "Twelve firmware jobs in Ves, C, C++, Rust and Ada. All "
  (count)
  " results are right.")
 (:p :class "go"
  (:a :class "button" :href "results.html" "Search every result")
  " "
  (:a :href "#code" "See the code"))

 (:h2 :id "speed" "Speed on a PC")
 (:p :class "say"
  "Ves beside the fastest of the other six builds, on one core of a Ryzen 7 8845HS. Each bar is
   the time of one round, so shorter is faster. Over all twelve, Ves takes "
  (time-mean "C" "GCC -O2")
  " times as long as GCC at "
  (:code "-O2")
  ", "
  (time-mean "C" "Clang -O3")
  " times as long as Clang at "
  (:code "-O3")
  " and "
  (time-mean "Rust" "opt-level=3")
  " times as long as Rust. Beside the fastest build of each job it takes "
  (time-mean-best)
  " times as long.")
 (time-pairs)
 (:details :class "more"
  (:summary "All seven builds in ns")
  (:p :class "say"
   "Less is better, and the fastest in each row is marked. All seven tie on CRC-32, so it has no
    mark.")
  (time))
 (:p :class "say after"
  "Each time is the best of 15 turns, taken in three passes on 25 December 2026. From pass to pass
   half of the times change by less than 2 %, and none by more than 7 %.")
 (:p :class "say after"
  "Every program works out the CRC of the space packets bit by bit. Ves and Rust turn that loop
   into a table by themselves. GCC at "
  (:code "-O3")
  " writes a jump for each bit, which the processor often guesses wrong, so it takes about three
   times as long as at "
  (:code "-O2")
  ". Without this job Ves takes "
  (time-mean-without "ccsds")
  " times as long as GCC at "
  (:code "-O2")
  ".")

 (:h2 :id "work" "Speed on other processors")
 (:p :class "say"
  "We have no chips to time yet, so this counts instructions. 1.1× means 1.1 times as many as GCC
   at "
  (:code "-O2")
  ", over all twelve jobs. Without the space packets Ves takes "
  (work-without "ccsds")
  " times as many. Less is better, and the best in each row is marked.")
 (:p :class "say"
  "Ves proves while it builds that every index is in range. Rust and Ada check an index at run time
   when their compilers can't prove it, and C and C++ check none.")
 (:p :class "say"
  "Ves runs the FIR filter with "
  (:a :href "guide/cpu.html#simd" "SIMD")
  ". One round takes 2,197 instructions on x86-64, and 7,631 with SIMD turned off. On the Cortex-M4
   it takes 3,469 and 6,608, and on Arm 64 1,741 and 6,349.")
 (speed)

 (:h2 :id "size" "Size")
 (:p :class "say"
  "All twelve programs together, with every byte that gets loaded. 1 KB is 1,000 bytes. We lose
   this one. Every program carries a part that starts it and prints the answer, and in Ves it
   reports faults too. That part is "
  (fixed-part "Ves")
  " bytes in Ves and "
  (fixed-part "C")
  " in C, and these twelve small programs carry it twelve times. Without it, Ves takes "
  (job-code)
  " times the bytes of GCC at "
  (:code "-Os")
  ". The smallest in each row is marked.")
 (program-size)

 (:h2 :id "library" "What the library costs on a chip")
 (:p :class "say"
  "The most that one call can ever take on an STM32F405. The build works this out, so you can plan
   with it. A Ves program runs that chip at 16 MHz so far. Nobody has measured these cycles on a
   physical chip yet.")
 (library-cost)

 (:h2 :id "since" "Since our first compiler")
 (:p :class "say"
  "How many instructions Ves takes for the same jobs, with GCC at "
  (:code "-O2")
  " as 1×. Our first compiler did its sums in 64 bits on every chip. "
  (version)
  " uses the registers the chip has.")
 (since)

 (:h2 :id "build" "Build time")
 (:p :class "say"
  "Processor time to build all twelve programs for x86-64, on 25 December 2026. Ves checks every
   function in its time, and it writes the image itself, with no assembler and no linker. Shorter
   is faster.")
 (build-time)

 (:h2 :id "compiler" "The size of the compiler")
 (:p :class "say"
  "The Ves number is the compiler with its whole library, for every target it has. The GCC number
   is its C and C++ compilers, driver, assembler and linker for Arm alone. The Rust number is "
  (:code "rustc")
  " with the LLVM it ships with. Shorter is smaller.")
 (compiler-size)

 (:h2 :id "hello" "A program that prints one line")
 (:p :class "say"
  "On x86-64 Linux, with whatever each language needs to run already inside the file. You can make
   C this small too, if you throw out its library and write the start-up code yourself. Shorter is
   smaller here too.")
 (hello-size)

 (:h2 :id "code" "The programs")
 (:p :class "say"
  "We wrote each one the way people who use that language would write it, then tuned it. If you
   can make one faster, "
  (:a :href "https://github.com/Kothar-Systems/veslang-website/issues" "tell us")
  ".")
 (jobs)

 (:h2 :id "math" "The math library")
 (:p :class "say"
  (:a :href "math.html" "Sine, square root and 22 more")
  ", with how often they miss the closest number and their speed beside C.")

 (:h2 :id "how" "How we measured")
 (:ul
  (:li
   "GCC and GNAT 14.2, Clang 20.1, Rust 1.100 and "
   (version)
   " with "
   (:code "proof = Errors")
   ", from 22 to 25 December 2026.")
  (:li
   "Every program prints an answer. A separate version in Common Lisp works out what it should be,
    and a result only counts when they match after one round and again after several.")
  (:li
   "The input of each round comes from the round before it, so no compiler can work out a part of
    the answer while it builds.")
  (:li
   "Work is the number of instructions in one round, counted one by one. The start-up code and the
    printing are left out. Flash wait states and caches aren't counted.")
  (:li
   (version)
   " runs these as Linux programs on all five instruction sets. C, C++, Rust and Ada run on Linux
    too for x86-64 and 64 bit Arm, and on a simulated board for the other three.")
  (:li "Size is every byte that gets loaded, with the start-up code and the code that prints.")
  (:li "A figure with × is the geometric mean of the twelve jobs.")
  (:li
   "Build time is processor time on a Ryzen 7 8845HS under Debian 13, best of 18. The six
    compilers took turns.")
  (:li
   "Times in ns come from the same computer. All builds ran the same number of rounds on the same
    core, one after the other, and each run lasted 15 to 230 ms. The time to start a program is
    taken off.")
  (:li "The index also holds every result of our first compiler, on 19 platforms.")
  (:li
   "The sources, the runners and the raw numbers of the twelve jobs are in "
   (:a :href "https://github.com/Kothar-Systems/veslang-website/tree/main/bench" "one folder")
   ".")))
