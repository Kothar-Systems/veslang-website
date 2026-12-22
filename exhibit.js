(function () {
  var box = document.getElementById("exhibit");
  var still = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  var sides = [].map.call(box.querySelectorAll("[data-side]"), function (side) {
    return {
      box: side,
      cells: side.querySelectorAll(".bytes i"),
      said: side.querySelector(".said")
    };
  });
  var c = sides[0];
  var ves = sides[1];
  var refused = ves.said.innerHTML;
  var progress = document.getElementById("progress");
  var button = document.getElementById("read");
  var old = [];
  var fresh = [];
  var at = 0;
  var early = false;
  var pause = 0;
  var timer = null;

  function hex(n) {
    return (n < 16 ? "0" : "") + n.toString(16).toUpperCase();
  }

  function packet() {
    var sum = 0;
    fresh = [0x7E];
    for (var i = 1; i < 63; i++) fresh.push((i * 37 + Math.floor(Math.random() * 251)) % 256);
    fresh.forEach(function (n) { sum = (sum + n) % 256; });
    fresh.push(sum);
    if (fresh[63] === old[63]) {
      fresh[62] = (fresh[62] + 1) % 256;
      fresh[63] = (fresh[63] + 1) % 256;
    }
  }

  function start() {
    old = [].map.call(c.cells, function (cell) { return parseInt(cell.textContent, 16); });
    packet();
    at = 0;
    early = false;
    pause = 0;
    sides.forEach(function (side) {
      side.cells.forEach(function (cell) { cell.className = ""; });
    });
    ves.box.classList.add("held");
    ves.box.classList.remove("back-to-you");
    c.said.innerHTML = "<b>It builds.</b> DMA is writing, and nothing stops you from reading.";
    ves.said.innerHTML = refused;
    button.disabled = false;
    draw();
  }

  function draw() {
    progress.textContent = at + " of 64 bytes written";
  }

  function step() {
    if (at < 64) {
      sides.forEach(function (side) {
        side.cells[at].textContent = hex(fresh[at]);
        side.cells[at].classList.add("new");
      });
      at++;
      draw();
      if (at === 26 && !early && !still) read();
      if (at === 64) finish();
    } else if (++pause > 60) {
      start();
    }
  }

  function finish() {
    ves.box.classList.remove("held");
    ves.box.classList.add("back-to-you");
    ves.said.innerHTML = "<b>DMA is done.</b> <code>Done(bytes)</code> hands you "
      + "<code>frame</code>, and now you can read it.";
    if (early) {
      c.cells[63].classList.remove("read");
      c.said.innerHTML = "<b>Too late.</b> The byte is 0x" + hex(fresh[63]) + " now, and your "
        + "program already used 0x" + hex(old[63]) + ".";
    }
  }

  function read() {
    if (at === 64) {
      c.said.innerHTML = "<b>It builds.</b> You read 0x" + hex(fresh[63]) + ", and it's right. "
        + "This time you waited long enough.";
      return;
    }
    early = true;
    c.cells[63].classList.add("read");
    c.said.innerHTML = "<b>It builds.</b> You read 0x" + hex(old[63]) + ". That's an old byte. "
      + "DMA hasn't got there yet.";
  }

  function run() {
    if (!timer) timer = window.setInterval(step, 75);
  }

  function rest() {
    window.clearInterval(timer);
    timer = null;
  }

  box.querySelector(".controls").hidden = false;
  button.addEventListener("click", function () {
    read();
    run();
  });
  document.getElementById("again").addEventListener("click", function () {
    start();
    run();
  });
  start();
  if (!still && "IntersectionObserver" in window) {
    new IntersectionObserver(function (seen) {
      if (seen[0].isIntersecting) run();
      else rest();
    }, { threshold: 0.35 }).observe(box);
  }

  var film = document.getElementById("landing");
  var hold = document.getElementById("pause");
  var stopped = still;

  function play() {
    if (!film.src) {
      film.src = window.innerWidth > 800 ? film.dataset.wide : film.dataset.narrow;
    }
    film.play();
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
