(function () {
  var input = document.getElementById("find");
  var found = document.getElementById("found");
  var toc = document.querySelector(".toc");
  var index = [];
  var asked = false;
  var source = document.currentScript.dataset.index;
  var at = -1;

  var narrow = window.matchMedia("(max-width: 800px)");
  var side = document.querySelector(".side");
  var here = document.querySelector('.toc a[aria-current="page"]');

  function fold() {
    toc.open = !narrow.matches;

    if (here && toc.open) {
      side.scrollTop = here.offsetTop - side.clientHeight / 3;
    }
  }

  fold();
  narrow.addEventListener("change", fold);

  if (window.matchMedia("(hover: none)").matches) {
    input.placeholder = "Search the guide";
  }

  function load() {
    if (asked) return;
    asked = true;
    var script = document.createElement("script");
    script.src = source;
    script.onload = function () {
      index = window.VES_INDEX;
      show();
    };
    document.head.appendChild(script);
  }

  toc.addEventListener("keydown", function (event) {
    if (event.key === "Escape" && narrow.matches && toc.open) {
      toc.open = false;
      toc.querySelector("summary").focus();
    }
  });

  var tables = [].slice.call(document.querySelectorAll(".scroll > table:not(.index)"));

  function fit() {
    tables.forEach(function (table) {
      table.classList.remove("fold");
      var cells = [].slice.call(table.querySelectorAll("td, th"));
      var tight = cells.some(function (cell) {
        var edge = cell.getBoundingClientRect().right;

        return cell.scrollWidth > cell.clientWidth + 1 ||
          [].some.call(cell.querySelectorAll("code"), function (code) {
            return code.getBoundingClientRect().right > edge;
          });
      });
      var prose = [].some.call(table.querySelectorAll("td:first-child"), function (cell) {
        return cell.textContent.length > 24 && !cell.querySelector("code");
      });
      var columns = table.querySelector("th:nth-child(3)") ? 620 : prose ? 480 : 0;
      var narrow = table.offsetWidth < columns;
      table.classList.toggle("fold", tight || narrow);
    });
  }

  window.addEventListener("resize", fit);
  document.fonts.ready.then(fit);

  input.addEventListener("focus", load);
  input.addEventListener("input", load);

  function score(row, words) {
    var total = 0;
    var fields = [row[1].toLowerCase(), row[0].toLowerCase(), row[3].toLowerCase()];

    for (var i = 0; i < words.length; i++) {
      var best = 0;
      if (!fields[0] && fields[1].indexOf(words[i]) === 0) best = 14;
      else if (fields[0].indexOf(words[i]) === 0) best = 12;
      else if (fields[0].indexOf(words[i]) > 0) best = 8;
      else if (fields[1].indexOf(words[i]) >= 0) best = 6;
      else if (fields[2].indexOf(words[i]) >= 0) best = 1;
      if (!best) return 0;
      total += best;
    }

    return total;
  }

  function show() {
    var words = input.value.toLowerCase().split(/\s+/).filter(Boolean);
    found.textContent = "";
    at = -1;
    found.hidden = !words.length;
    toc.hidden = !!words.length;
    if (!words.length) return;
    var hits = index
      .map(function (row) { return [score(row, words), row]; })
      .filter(function (hit) { return hit[0]; })
      .sort(function (first, second) { return second[0] - first[0]; })
      .slice(0, 14);
    hits.forEach(function (hit) {
      var row = hit[1];
      var item = document.createElement("li");
      var link = document.createElement("a");
      var under = document.createElement("span");
      link.href = row[2];
      link.textContent = row[1] || row[0];
      under.textContent = row[1] ? row[0] : row[3].split(". ")[0].replace(/\.$/, "");
      link.appendChild(under);
      item.appendChild(link);
      found.appendChild(item);
    });

    if (!hits.length) {
      var none = document.createElement("li");
      none.textContent = "Nothing in the guide matches.";
      found.appendChild(none);
    }
  }

  function move(step) {
    var links = found.querySelectorAll("a");
    if (!links.length) return;
    if (at >= 0) links[at].classList.remove("on");
    at = (at + step + links.length) % links.length;
    links[at].classList.add("on");
    links[at].scrollIntoView({ block: "nearest" });
  }

  input.addEventListener("input", show);
  input.addEventListener("keydown", function (event) {
    if (event.key === "ArrowDown") { move(1); event.preventDefault(); }
    if (event.key === "ArrowUp") { move(-1); event.preventDefault(); }
    if (event.key === "Escape") { input.value = ""; show(); input.blur(); }

    if (event.key === "Enter") {
      var links = found.querySelectorAll("a");
      if (links.length) window.location.href = links[Math.max(at, 0)].href;
    }
  });
  found.addEventListener("click", function (event) {
    if (event.target.closest("a")) {
      input.value = "";
      show();
    }
  });
  document.addEventListener("keydown", function (event) {
    if (event.key === "/" && document.activeElement !== input) {
      event.preventDefault();
      input.focus();
    }
  });
})();
