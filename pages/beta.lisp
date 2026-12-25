(:canvas :id "stars" :data-src "web/img/stars.bin" :aria-hidden "true")

(:main :id "main" :class "wrap plain"
 (:h1 "Join the beta")
 (:p :class "about"
  (version)
  " is a beta. We give it to companies and other interested parties, such as a lab, a university or
   a chip maker, that want to try it on firmware of their own.")
 (:p :class "go"
  (sign-up)
  " "
  (:a :href "works.html" "What works"))

 (:h2 :id "get" "What you get")
 (:ul
  (:li "The source of the compiler, the standard library, the tools and the editor.")
  (:li
   "One setup file that "
   (:a :href "guide/install.html" "installs all of it")
   " on Linux with an x86-64 processor.")
  (:li "The " (:a :href "guide/index.html" "guide") ", which everyone can read."))

 (:h2 :id "expect" "Before version 1.0")
 (:ul
  (:li
   "The language and the library still change. Code you write today may need changes for the next
    version.")
  (:li "Nothing has run on a physical board yet.")
  (:li
   "The crypto and math libraries have not been professionally audited. Have them reviewed before
    you rely on them for safety, money or secrets. An audit is planned before version 1.0.")
  (:li (:a :href "works.html" "What works") " lists every part, its test and what's missing."))

 (:h2 :id "sign-up" "How to sign up")
 (:ol
  (:li
   "Write to "
   (:a :href "mailto:Kothar-Systems@pm.me" "Kothar-Systems@pm.me")
   " with the name and website of your company or organisation, what you want to build, your chips
    and the GitHub accounts to invite.")
  (:li "We answer by email.")
  (:li "Once you're in, we invite the accounts you named. They can read the source and download the
        setup.")))
