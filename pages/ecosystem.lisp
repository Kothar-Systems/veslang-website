(:canvas :id "stars" :data-src "web/img/stars.bin" :aria-hidden "true")

(:main :id "main" :class "wrap shelf"
 (:h1 "Ecosystem")
 (:p :class "say"
  "What comes with Ves: a standard library, tools, and support for your editor. Start with what
   you want to do.")
 (:ul :class "jump"
  (:li (:a :href "#do" "Tasks"))
  (:li (:a :href "#alph" "Boards that share work"))
  (:li (:a :href "#math" "Math"))
  (:li (:a :href "#crypto" "Crypto"))
  (:li (:a :href "#editors" "Editors"))
  (:li (:a :href "#missing" "What's missing")))

 (:section :id "do"
  (:div :class "lede"
   (:h2 "Tasks")
   (:p
    "Each link goes to the page that teaches it. Beside it are the modules and commands you'd use,
     out of "
    (:a :href "guide/library.html" (library-count) " in the library")
    "."))
  (tasks))

 (:section :id "alph"
  (:div :class "lede"
   (:h2 "Boards that share work")
   (:p
    "Say a rover has three small computers. One drives the motor, one runs the camera and one
     draws the map. When one loses power, the other two notice and take over its job.")
   (:p
    "Each bar is one board's time, and the filled part is its work. The rest is free. Switch a
     board off and watch."))
  (cluster)
  (:div :class "split"
   (:div
    (:h3 "The plan")
    (:p
     "Every board has the same plan, shown here. For each job it lists the boards that can do it,
      the first choice first, and how much of a board's time it takes. The boards tell each other
      a few times a second that they're there. No board is the leader.")
    (:p
     "The last line runs in the build. It tries every way to lose one board, and it stops the
      build when another would get more than 100 % to do.")
    (:p
     "Two boards must never drive the motor at once. So that job needs two boards that agree, and
      with only one left, the motor stops.")
    (:p (:a :href "guide/alph.html" "Boards that work together in the guide")))
   (ves "plan.ves" :mark "9")))

 (:section :id "math"
  (:div :class "lede"
   (:h2 "Math")
   (:p
    "Each function gives the number closest to the true answer. We tried 24 of them on every "
    (:code "f32")
    " they take. These are the inputs where Ves and glibc 2.41 miss the closest one:"))
  (math-few)
  (:div :class "split"
   (:div
    (:h3 "The angle of a boat at rest")
    (:p
     (:code "atan2f")
     " in C says that its course is 0, which is due north. In Ves "
     (:code "angle_of")
     " gives "
     (:code "Nothing")
     ", and the program has to say what happens.")
    (:p
     "The library also has fixed point, angles that wrap by themselves, numbers as text and random
      numbers. It uses whole numbers inside, so it needs no float unit.")
    (:p
     (:a :href "guide/math.html" "Math in the guide")
     (:br)
     (:a :href "math.html" "All results and the speed beside C")))
   (ves "course.ves" :mark "6")))

 (:section :id "crypto"
  (:div :class "lede"
   (:h2 "Crypto")
   (:p
    "Sealed messages, signatures, key exchange, encrypted drives and signed boot. All 84,467 test
     cases give the right answer in all five instruction sets."))
  (:div :class "split"
   (:div
    (:h3 "A nonce used twice")
    (:p
     "Seal two messages with the same nonce and the seal is broken for both. In C that builds.
      Here "
     (:code "seal")
     " takes the nonce, so there's nothing left to use twice.")
    (:p "We tried 82 kinds of misuse, and the build refused all of them.")
    (:p (:a :href "guide/crypto.html" "Crypto in the guide")))
   (ves "nonce.ves" :stop "V0521:13")))

 (:section :id "editors"
  (:div :class "lede"
   (:h2 "Editors")
   (:p
    (:a :href "guide/editor.html" "The Ves editor")
    " builds, runs and debugs a program while you write it.")
   (:p
    "Any other editor with a language server can use "
    (:code "ves serve")
    ". You get errors as you type, names and types on hover, and a name changed through a whole
     project. Move a file, and its module gets the new name everywhere.")
   (:p "There are colours for VS Code, Emacs and everything that uses tree-sitter.")))

 (:section :id "missing"
  (:div :class "lede"
   (:h2 "What's missing")
   (:p
    "No part of the library has run on a physical board. Crypto and Math have not been
     professionally audited. The TLS client knows a server by its key and reads no certificate. A web page of a
     board has no TLS, so it belongs on a line you trust."))))
