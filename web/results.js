(function () {
  var data = window.VES_RESULTS;
  var body = document.querySelector("#index tbody");
  var count = document.getElementById("count");
  var more = document.getElementById("more");
  var search = document.getElementById("search");
  var selects = {
    program: document.getElementById("program"),
    platform: document.getElementById("platform"),
    language: document.getElementById("language")
  };
  var heads = document.querySelectorAll("#index th button");
  var step = 60;
  var shown = step;
  var sort = { key: "program", up: true };

  var rows = data.rows.map(function (row) {
    var kind = data.kinds[row[2]];

    return {
      job: data.jobs[row[0]], platform: data.platforms[row[1]], language: kind[0], mode: kind[1],
      bytes: row[3], work: row[4], times: row[5], cycles: data.cycles.indexOf(row[1]) >= 0,
      order: row[0] * 100 + row[1],
      text: [data.jobs[row[0]].join(" "), data.platforms[row[1]].join(" "), kind.join(" ")]
        .join(" ").toLowerCase()
    };
  });

  function fill(select, items) {
    items.forEach(function (item) {
      var option = document.createElement("option");
      option.value = item[0];
      option.textContent = item[1];
      select.appendChild(option);
    });
  }

  fill(selects.program, data.jobs);
  fill(selects.platform, data.platforms);
  var names = [];
  data.kinds.forEach(function (kind) {
    if (names.indexOf(kind[0]) < 0) names.push(kind[0]);
  });
  fill(selects.language, names.map(function (name) { return [name, name]; }));

  var names = ["Program", "Platform", "Language", "Build", "Size", "Work", "Vs the best"];

  function cell(row, text, kind) {
    var td = document.createElement("td");
    td.dataset["in"] = names[row.children.length];
    if (kind) td.className = kind;
    if (typeof text === "string") td.textContent = text;
    else td.appendChild(text);
    row.appendChild(td);
  }

  function matches(row, words) {
    if (selects.program.value && row.job[0] !== selects.program.value) return false;
    if (selects.platform.value && row.platform[0] !== selects.platform.value) return false;
    if (selects.language.value && row.language !== selects.language.value) return false;

    return words.every(function (word) { return row.text.indexOf(word) >= 0; });
  }

  function compare(first, second) {
    var key = sort.key;

    if (key === "work" || key === "times") {
      if (!first.work !== !second.work) return first.work ? -1 : 1;
    }

    var left = key === "program" ? first.order : key === "platform" ? first.platform[1]
      : key === "language" ? first.language + first.mode : first[key];
    var right = key === "program" ? second.order : key === "platform" ? second.platform[1]
      : key === "language" ? second.language + second.mode : second[key];
    var place = (second.language === "Ves") - (first.language === "Ves");
    var tie = first.order - second.order || place || first.work - second.work;
    var order = left < right ? -1 : left > right ? 1 : tie;

    return sort.up ? order : -order;
  }

  function draw() {
    var words = search.value.toLowerCase().split(/\s+/).filter(Boolean);
    var hits = rows.filter(function (row) { return matches(row, words); }).sort(compare);
    body.textContent = "";
    hits.slice(0, shown).forEach(function (row) {
      var tr = document.createElement("tr");
      var link = document.createElement("a");
      link.href = "results/" + row.job[0] + ".html";
      link.textContent = row.job[1];
      if (row.language === "Ves") tr.className = "ves";
      cell(tr, link);
      cell(tr, row.platform[1]);
      cell(tr, row.language);
      cell(tr, row.mode, "mode");
      cell(tr, row.bytes.toLocaleString("en") + " bytes", "num");
      var unit = row.cycles ? " cycles" : " instr.";
      cell(tr, row.work ? row.work.toLocaleString("en") + unit : "", "num");
      cell(tr, row.times ? row.times.toFixed(row.times < 10 ? 2 : 0) + "×" : "", "num");
      body.appendChild(tr);
    });
    var noun = hits.length === 1 ? " result" : " results";
    count.textContent = hits.length.toLocaleString("en") + noun;
    more.hidden = hits.length <= shown;
    heads.forEach(function (head) {
      var on = head.dataset.key === sort.key;
      var way = sort.up ? "ascending" : "descending";
      head.parentNode.setAttribute("aria-sort", on ? way : "none");
    });
  }

  function save() {
    var parts = [];
    if (search.value) parts.push("q=" + encodeURIComponent(search.value));
    Object.keys(selects).forEach(function (key) {
      if (selects[key].value) parts.push(key + "=" + encodeURIComponent(selects[key].value));
    });
    var query = parts.length ? "?" + parts.join("&") : "";
    history.replaceState(null, "", location.pathname + query);
  }

  function change() {
    shown = step;
    draw();
    save();
  }

  var asked = new URLSearchParams(location.search);
  search.value = asked.get("q") || "";
  Object.keys(selects).forEach(function (key) {
    selects[key].value = asked.get(key) || "";
    selects[key].addEventListener("change", change);
  });
  search.addEventListener("input", change);
  heads.forEach(function (head) {
    head.addEventListener("click", function () {
      sort = { key: head.dataset.key, up: sort.key === head.dataset.key ? !sort.up : true };
      draw();
    });
  });
  more.addEventListener("click", function () {
    shown += 200;
    draw();
  });
  draw();
})();
