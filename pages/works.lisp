(:canvas :id "stars" :data-src "web/img/stars.bin" :aria-hidden "true")

(:main :id "main" :class "wrap plain"
 (:div :class "parts-lead"
  (:div
   (:h1 "What works and what's missing")
   (:p
    "Version 6 of the compiler on "
    (works-when)
    ". Of its "
    (works-count)
    " parts, "
    (works-count-whole)
    " work, "
    (works-count-gap)
    " work with a gap and "
    (works-count-none)
    " don't work yet. Nothing has run on a physical board yet."))
  (works-figure))
 (works-jump)
 (works-list))
