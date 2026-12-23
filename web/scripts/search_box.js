/* The box that searches the whole site. The index loads when somebody first opens it. */

(() => {
    const { index: indexAddress, up: rootAddress } = document.currentScript.dataset;
    const LETTERS_SHOWN = 150;

    const box = document.getElementById("site-search");
    const openButton = document.querySelector(".search-button");
    const input = document.getElementById("find");
    const list = document.getElementById("found");
    const hints = document.getElementById("hints");
    const state = { isAsked: false, chosen: -1 };

    const cutText = (text, words) => {
        const found = Math.max(0, text.toLowerCase().indexOf(words[0]));
        const start = found < 60 ? 0 : text.lastIndexOf(" ", found - 30) + 1;

        return (start ? "… " : "") + text.slice(start, start + LETTERS_SHOWN);
    };

    const makeElement = (tag, text) => {
        const element = document.createElement(tag);
        element.textContent = text;

        return element;
    };

    const makeItem = (row, words) => {
        const item = document.createElement("li");
        const link = document.createElement("a");

        link.href = rootAddress + row.link;
        link.append(
            makeElement(row.kind === "call" ? "code" : "b", row.title),
            makeElement("i", row.page),
            makeElement("span", cutText(row.text, words)),
        );

        item.append(link);

        return item;
    };

    const makeEmptyItem = (query) => {
        const item = makeElement("li", `Nothing on this site has “${query}”.`);
        item.className = "none";

        return item;
    };

    const showAnswers = () => {
        const query = input.value.trim();
        const words = searchIndex.pickWords(query);
        const rows = words.length ? searchIndex.findRows(query, words) : [];
        const items = rows.map((row) => makeItem(row, words));

        if (words.length && !rows.length && searchIndex.isLoaded()) {
            items.push(makeEmptyItem(query));
        }

        state.chosen = -1;
        hints.hidden = words.length > 0;

        list.replaceChildren(...items);
        list.scrollTop = 0;
    };

    const chooseAnswer = (step) => {
        const links = [...list.querySelectorAll("a")];

        if (!links.length) {
            return;
        }

        links[state.chosen]?.classList.remove("on");
        state.chosen = (state.chosen + step + links.length) % links.length;

        links[state.chosen].classList.add("on");
        links[state.chosen].scrollIntoView({ block: "nearest" });
    };

    const followAnswer = () => {
        const link = list.querySelectorAll("a")[Math.max(state.chosen, 0)];

        if (link) {
            box.close();
            location.href = link.href;
        }
    };

    const openBox = () => {
        if (!state.isAsked) {
            state.isAsked = true;
            searchIndex.loadRows(indexAddress, showAnswers);
        }

        box.showModal();
        input.select();
    };

    const KEYS = {
        ArrowDown: () => chooseAnswer(1),
        ArrowUp: () => chooseAnswer(-1),
        Enter: followAnswer,
    };

    const handleKey = (event) => {
        if (KEYS[event.key]) {
            event.preventDefault();
            KEYS[event.key]();
        }
    };

    const isTyping = () => document.activeElement.matches("input, textarea, select");

    const handleShortcut = (event) => {
        const isSlash = event.key === "/" && !isTyping();
        const isControlK = event.key.toLowerCase() === "k" && (event.ctrlKey || event.metaKey);

        if ((isSlash || isControlK) && !box.open) {
            event.preventDefault();
            openBox();
        }
    };

    const handleClick = (event) => {
        if (event.target === box || event.target.closest("#found a, .close")) {
            box.close();
        }
    };

    const useHint = (event) => {
        const hint = event.target.closest("button");

        if (hint) {
            input.value = hint.textContent;
            input.focus();

            showAnswers();
        }
    };

    openButton.addEventListener("click", openBox);
    input.addEventListener("input", showAnswers);
    input.addEventListener("keydown", handleKey);
    box.addEventListener("click", handleClick);
    hints.addEventListener("click", useHint);
    document.addEventListener("keydown", handleShortcut);
})();
