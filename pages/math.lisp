(:canvas :id "stars" :data-src "web/img/stars.bin" :aria-hidden "true")

(:main :id "main" :class "wrap plain"
 (:p :class "back" (:a :href "benchmarks.html" "Benchmarks"))
 (:h1 "The math library")
 (:p :class "about"
  "Each function gives the number closest to the true answer. We tried 24 functions of one "
  (:code "f32")
  " on every input they take, on x86-64, and each answer was the closest one.")

 (:h2 :id "right" "Answers that miss the closest number")
 (:p :class "say"
  "A function misses when another "
  (:code "f32")
  " is closer to the true answer. The true answers come from MPFR, and all of this ran on x86-64.
   C is glibc 2.41, and the C standard doesn't ask for the closest number. Both ran on every
   input. C misses none on "
  (math-c-right)
  " of the 24, and on the others it's off by one or two places.")
 (math-functions)
 (:p :class "say after"
  "C has no function for 1 over the square root, so that row is "
  (:code "1/sqrtf")
  ", which rounds twice.")

 (:h2 :id "processors" "Other processors")
 (:p :class "say"
  "On 64 bit Arm, both widths of RISC-V, and Thumb we ran the hardest known inputs, the edges and
   100,000 random inputs for each function in an emulator. None missed. No chip has run them yet.")

 (:h2 :id "work" "Speed on a Cortex-M4")
 (:p :class "say"
  "Instructions (instr.) for one call, averaged over 1,000 random inputs in an emulator. C is
   newlib, built with GCC. Ves uses whole numbers only, so it needs no float unit. Without one,
   Ves takes the fewest instructions on every function both have. With one, C takes fewer on "
  (math-c-faster)
  ".")
 (math-work)

 (:h2 :id "desktop" "Speed on x86-64")
 (:p :class "say"
  "How many times as long as glibc 2.41 Ves takes for one call, on a Ryzen 7 8845HS. Below 1× Ves
   is faster. One by one means that each call waits for the answer of the last. Overlapped means
   that the calls don't need each other, so the processor works on several at once.")
 (:p :class "say" (math-time-said))
 (math-time)
 (:p :class "say after"
  "Ves and C ran right after each other in 40 rounds, in five passes. A number is marked when Ves
   was faster in every pass.")

 (:h2 :id "angle" "The angle of a vector")
 (:p :class "say"
  (:code "angle_of(up, across)")
  " gives the angle of a vector in all four quarters, like "
  (:code "atan2f")
  " in C. A vector of length 0 has no angle. C gives 0 there, and Ves gives "
  (:code "Nothing")
  ", so the program has to say what happens.")
 (:p :class "say"
  "We compared a million random pairs with MPFR. Ves gave the closest "
  (:code "f32")
  " every time, on x86-64 and on an emulated Cortex-M4. So did glibc. newlib missed it on "
  (angle-missed)
  " of them.")
 (:p :class "say"
  "Instructions for one call on the emulated Cortex-M4, with C from newlib. Shorter is faster:")
 (angle-work)
 (:p :class "say after" "On x86-64 glibc was about three times as fast as Ves.")

 (:h2 :id "text" "Numbers to text and back")
 (:p :class "say"
  "A float becomes the shortest decimal that reads back as the same number. We wrote every "
  (:code "f32")
  " as text and read every one back on x86-64, and none came out wrong. It needs no heap.")
 (:p :class "say"
  "These are the instructions for one call on an emulated Cortex-M4, averaged over 200 random
   numbers of any size. C is newlib with "
  (:code "printf")
  ", "
  (:code "strtof")
  " and "
  (:code "strtod")
  ". C++ is "
  (:code "std::to_chars")
  " and "
  (:code "std::from_chars")
  ", and Rust is its core library. C writes 9 or 17 digits, and the others write the shortest
   text. GCC built C and C++ at "
  (:code "-O2")
  ", and Rust is at "
  (:code "opt-level=3")
  ".")
 (text-any)
 (:p :class "say after"
  "The same calls with numbers like 23.47, and whole numbers below 100,000:")
 (text-short)
 (:p :class "say after"
  "Ves takes fewer instructions than C on every call, and the fewest of all on whole numbers. Rust
   reads floats faster, and C++ reads and writes most of them faster. A program that makes all six
   calls grows by:")
 (text-size)

 (:h2 :id "how" "The data")
 (:p :class "say"
  "All "
  (math-count)
  " results are in "
  (:a :href "https://github.com/Kothar-Systems/veslang-website/blob/main/bench/math.json"
   "one file")
  ", with what each was judged on. The count of "
  (:a :href "https://github.com/Kothar-Systems/veslang-website/tree/main/bench/math_work"
   "instructions")
  " and the tests of "
  (:a :href "https://github.com/Kothar-Systems/veslang-website/tree/main/bench/angle_of" "angles")
  " and of "
  (:a :href "https://github.com/Kothar-Systems/veslang-website/tree/main/bench/number_text"
   "numbers and text")
  " have their own folders."))
