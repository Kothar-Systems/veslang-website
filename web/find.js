/* The search of the guide. Its index loads when somebody first uses it. */

(() => {
    const input = document.getElementById("find");
    const found = document.getElementById("found");
    const contents = document.querySelector(".toc");
    const source = document.currentScript.dataset.index;
    const MOST = 12;
    let rows = [];
    let isAsked = false;
    let place = -1;

    /* Words stand between spaces, so " str" finds the start of a word and " str " all of it. */
    const spread = (text) => {
        const plain = text.toLowerCase().replace(/[\s(),;"'“”‘’`{}[\]]+/g, " ");

        return ` ${plain} `.replace(/[.:]+(?= )/g, "");
    };

    const load = () => {
        if (isAsked) {
            return;
        }

        isAsked = true;
        const script = document.createElement("script");
        script.src = source;

        script.onload = () => {
            rows = window.VES_INDEX.map(([chapter, section, link, text, words]) => ({
                chapter,
                section,
                link,
                text,
                fields: [spread(section || chapter), spread(words), spread(chapter), spread(text)],
            }));
            show();
        };

        document.head.appendChild(script);
    };

    const rateWord = (fields, word) => {
        const [title, words, chapter, text] = fields;

        if (words.includes(` ${word} `)) {
            return 14;
        }

        if (title.includes(` ${word} `)) {
            return 12;
        }

        if (title.includes(` ${word}`)) {
            return 8;
        }

        if (chapter.includes(` ${word}`)) {
            return 6;
        }

        if (words.includes(` ${word}`)) {
            return 4;
        }

        return text.includes(` ${word} `) ? 2 : Number(text.includes(` ${word}`));
    };

    const rate = (row, words) => {
        const points = words.map((word) => rateWord(row.fields, word));

        return points.includes(0) ? 0 : points.reduce((sum, one) => sum + one, 0);
    };

    const makeItem = (row) => {
        const item = document.createElement("li");
        const link = document.createElement("a");
        const under = document.createElement("span");
        link.href = row.link;
        link.textContent = row.section || row.chapter;
        under.textContent = row.section ? row.chapter : row.text.split(". ")[0].replace(/\.$/, "");
        link.appendChild(under);
        item.appendChild(link);

        return item;
    };

    const show = () => {
        const words = spread(input.value).split(" ").filter(Boolean);
        place = -1;
        found.hidden = !words.length;
        contents.hidden = Boolean(words.length);

        const hits = rows
            .map((row) => [rate(row, words), row])
            .filter(([points]) => points)
            .sort(([first], [second]) => second - first)
            .slice(0, MOST)
            .map(([, row]) => makeItem(row));

        if (!hits.length) {
            const none = document.createElement("li");
            none.textContent = "Nothing in the guide matches.";
            hits.push(none);
        }

        found.replaceChildren(...hits);
    };

    const move = (step) => {
        const links = [...found.querySelectorAll("a")];

        if (!links.length) {
            return;
        }

        links[place]?.classList.remove("on");
        place = (place + step + links.length) % links.length;
        links[place].classList.add("on");
        links[place].scrollIntoView({ block: "nearest" });
    };

    const clear = () => {
        input.value = "";
        show();
    };

    const open = () => {
        const link = found.querySelectorAll("a")[Math.max(place, 0)];

        if (link) {
            location.href = link.href;
        }
    };

    const KEYS = {
        ArrowDown: () => move(1),
        ArrowUp: () => move(-1),
        Enter: open,
        Escape: () => {
            clear();
            input.blur();
        },
    };

    if (matchMedia("(hover: none)").matches) {
        input.placeholder = "Search the guide";
    }

    input.addEventListener("focus", load);

    input.addEventListener("input", () => {
        load();
        show();
    });

    input.addEventListener("keydown", (event) => {
        if (KEYS[event.key]) {
            event.preventDefault();
            KEYS[event.key]();
        }
    });

    found.addEventListener("click", (event) => {
        if (event.target.closest("a")) {
            clear();
        }
    });

    document.addEventListener("keydown", (event) => {
        if (event.key === "/" && document.activeElement !== input) {
            event.preventDefault();
            input.focus();
        }
    });
})();
