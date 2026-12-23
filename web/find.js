/* The search of the whole site. Its index loads when somebody first opens it. */

(() => {
    const { index: source, up } = document.currentScript.dataset;
    const box = document.getElementById("site-search");
    const button = document.querySelector(".search-button");
    const input = document.getElementById("find");
    const found = document.getElementById("found");
    const hints = document.getElementById("hints");
    const MOST = 30;
    const WEIGHTS = { page: 5, section: 2, module: 3, call: 0, error: 0 };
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
            rows = window.VES_INDEX.map(([kind, page, title, link, text, words]) => ({
                kind,
                page,
                title,
                link,
                text,
                fields: [
                    spread(`${title} ${title.replaceAll("::", " ")}`), spread(words), spread(page),
                    spread(text),
                ],
            }));
            show();
        };

        document.head.appendChild(script);
    };

    const rateWord = (fields, word) => {
        const [title, words, page, text] = fields;

        if (words.includes(` ${word} `)) {
            return 14;
        }

        if (title.includes(` ${word} `)) {
            return 12;
        }

        if (title.includes(` ${word}`)) {
            return 8;
        }

        if (page.includes(` ${word}`)) {
            return 6;
        }

        if (words.includes(` ${word}`)) {
            return 4;
        }

        return text.includes(` ${word} `) ? 2 : Number(text.includes(` ${word}`));
    };

    const rate = (row, words, query) => {
        const points = words.map((word) => rateWord(row.fields, word));

        if (points.includes(0)) {
            return 0;
        }

        const isName = row.title.toLowerCase() === query;

        return points.reduce((sum, one) => sum + one, WEIGHTS[row.kind] + (isName ? 20 : 0));
    };

    /* The piece of the text around the first word that was asked for. */
    const cutText = (text, words) => {
        const at = Math.max(0, text.toLowerCase().indexOf(words[0]));
        const start = at < 60 ? 0 : text.lastIndexOf(" ", at - 30) + 1;

        return (start ? "… " : "") + text.slice(start, start + 150);
    };

    const makeItem = (row, words) => {
        const item = document.createElement("li");
        const link = document.createElement("a");
        const name = document.createElement(row.kind === "call" ? "code" : "b");
        const page = document.createElement("i");
        const text = document.createElement("span");
        link.href = up + row.link;
        name.textContent = row.title;
        page.textContent = row.page;
        text.textContent = cutText(row.text, words);
        link.append(name, page, text);
        item.append(link);

        return item;
    };

    const FILLERS = new Set("a an and do does how i in is of on the to what where with".split(" "));

    /* The words of a question without the small ones, unless it holds nothing else. */
    const pickWords = (query) => {
        const words = spread(query).split(" ").filter(Boolean);
        const telling = words.filter((word) => !FILLERS.has(word));

        return telling.length ? telling : words;
    };

    const show = () => {
        const query = input.value.trim().toLowerCase();
        const words = pickWords(query);
        place = -1;
        hints.hidden = Boolean(words.length);

        const hits = rows
            .map((row) => [rate(row, words, query), row])
            .filter(([points]) => words.length && points)
            .sort(([first], [second]) => second - first)
            .slice(0, MOST)
            .map(([, row]) => makeItem(row, words));

        if (words.length && rows.length && !hits.length) {
            const none = document.createElement("li");
            none.className = "none";
            none.textContent = `Nothing on this site has “${input.value.trim()}”.`;
            hits.push(none);
        }

        found.replaceChildren(...hits);
        found.scrollTop = 0;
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

    const open = () => {
        load();
        box.showModal();
        input.select();
    };

    const follow = () => {
        const link = found.querySelectorAll("a")[Math.max(place, 0)];

        if (link) {
            box.close();
            location.href = link.href;
        }
    };

    const KEYS = {
        ArrowDown: () => move(1),
        ArrowUp: () => move(-1),
        Enter: follow,
    };

    const isTyping = () => /^(INPUT|TEXTAREA|SELECT)$/.test(document.activeElement.tagName);

    button.addEventListener("click", open);
    input.addEventListener("input", show);

    input.addEventListener("keydown", (event) => {
        if (KEYS[event.key]) {
            event.preventDefault();
            KEYS[event.key]();
        }
    });

    box.addEventListener("click", (event) => {
        if (event.target === box || event.target.closest("#found a, .close")) {
            box.close();
        }
    });

    hints.addEventListener("click", (event) => {
        const hint = event.target.closest("button");

        if (hint) {
            input.value = hint.textContent;
            input.focus();
            show();
        }
    });

    document.addEventListener("keydown", (event) => {
        const isAsking = event.key === "/" && !isTyping();
        const isQuick = event.key.toLowerCase() === "k" && (event.ctrlKey || event.metaKey);

        if ((isAsking || isQuick) && !box.open) {
            event.preventDefault();
            open();
        }
    });
})();
