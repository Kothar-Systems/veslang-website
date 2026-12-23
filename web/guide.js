/* The contents beside a chapter, and the tables that fold where they have no room. */

(() => {
    const contents = document.querySelector(".toc");
    const side = document.querySelector(".side");
    const here = document.querySelector('.toc a[aria-current="page"]');
    const narrow = matchMedia("(max-width: 800px)");
    const tables = [...document.querySelectorAll(".scroll > table:not(.index)")];

    if (matchMedia("(hover: hover) and (pointer: fine)").matches) {
        document.getElementById("find").placeholder = "Press / to search";
    }

    const placeContents = () => {
        contents.open = !narrow.matches;

        if (here && contents.open) {
            side.scrollTop = here.offsetTop - side.clientHeight / 3;
        }
    };

    const isCut = (cell) => {
        const edge = cell.getBoundingClientRect().right;
        const codes = [...cell.querySelectorAll("code")];

        return (
            cell.scrollWidth > cell.clientWidth + 1 ||
            codes.some((code) => code.getBoundingClientRect().right > edge)
        );
    };

    const isSentence = (cell) => cell.textContent.length > 24 && !cell.querySelector("code");

    const leastWidth = (table) => {
        if (table.querySelector("th:nth-child(3)")) {
            return 620;
        }

        return [...table.querySelectorAll("td:first-child")].some(isSentence) ? 480 : 0;
    };

    const isBrief = (table) => {
        const values = [...table.querySelectorAll("td + td")];

        return (
            Boolean(table.querySelector("th:nth-child(3)")) &&
            values.every((cell) => cell.textContent.length <= 24)
        );
    };

    const foldTables = () => {
        for (const table of tables) {
            table.classList.remove("fold");
            const hasRoom = table.offsetWidth >= leastWidth(table);
            const isTight = [...table.querySelectorAll("td, th")].some(isCut);
            table.classList.toggle("fold", isTight || !hasRoom);
        }
    };

    tables.forEach((table) => table.classList.toggle("brief", isBrief(table)));
    placeContents();
    narrow.addEventListener("change", placeContents);

    contents.addEventListener("keydown", (event) => {
        if (event.key === "Escape" && narrow.matches && contents.open) {
            contents.open = false;
            contents.querySelector("summary").focus();
        }
    });

    addEventListener("resize", foldTables);
    document.fonts.ready.then(foldTables);
})();
