/* Folds the tables of a chapter into lists where they have no room. */

(() => {
    const LONGEST_SHORT_TEXT = 24;
    const PIXELS_FOR_THREE_COLUMNS = 620;
    const PIXELS_FOR_SENTENCES = 480;
    const tables = [...document.querySelectorAll(".scroll > table:not(.index)")];

    const hasThreeColumns = (table) => Boolean(table.querySelector("th:nth-child(3)"));

    const isShort = (cell) => cell.textContent.length <= LONGEST_SHORT_TEXT;

    const isSentence = (cell) => !isShort(cell) && !cell.querySelector("code");

    const isCut = (cell) => {
        const edge = cell.getBoundingClientRect().right;
        const codes = [...cell.querySelectorAll("code")];
        const isTooWide = cell.scrollWidth > cell.clientWidth + 1;

        return isTooWide || codes.some((code) => code.getBoundingClientRect().right > edge);
    };

    const findLeastWidth = (table) => {
        if (hasThreeColumns(table)) {
            return PIXELS_FOR_THREE_COLUMNS;
        }

        const firstCells = [...table.querySelectorAll("td:first-child")];

        return firstCells.some(isSentence) ? PIXELS_FOR_SENTENCES : 0;
    };

    const foldTable = (table) => {
        table.classList.remove("fold");

        const isNarrow = table.offsetWidth < findLeastWidth(table);
        const isTight = [...table.querySelectorAll("td, th")].some(isCut);

        table.classList.toggle("fold", isNarrow || isTight);
    };

    const foldTables = () => tables.forEach(foldTable);

    for (const table of tables) {
        const values = [...table.querySelectorAll("td + td")];
        const isBrief = hasThreeColumns(table) && values.every(isShort);

        table.classList.toggle("brief", isBrief);
    }

    addEventListener("resize", foldTables);
    document.fonts.ready.then(foldTables);
})();
