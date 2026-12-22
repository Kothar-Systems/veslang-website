(function () {
  var film = document.getElementById("landing");
  var hold = document.getElementById("pause");
  var stopped = window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  function play() {
    if (!film.src) {
      film.src = window.innerWidth > 800 ? film.dataset.wide : film.dataset.narrow;
    }
    film.play().catch(function () {});
  }

  function label() {
    hold.textContent = stopped ? "Play" : "Pause";
  }

  hold.hidden = false;
  label();
  hold.addEventListener("click", function () {
    stopped = !stopped;
    if (stopped) film.pause();
    else play();
    label();
  });
  if ("IntersectionObserver" in window) {
    new IntersectionObserver(function (seen) {
      if (seen[0].isIntersecting && !stopped) play();
      else film.pause();
    }, { threshold: 0.1 }).observe(film);
  }
})();
