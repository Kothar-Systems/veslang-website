(function () {
    var longestShortText = 24;
    var pixelsForThreeColumns = 620;
    var pixelsForSentences = 480;
    var tables = Array.from(document.querySelectorAll('.scroll > table:not(.index)'));
    function hasThreeColumns(table) {
        return Boolean(table.querySelector('th:nth-child(3)'));
    };
    function isShort(cell) {
        return cell.textContent.length <= longestShortText;
    };
    function isSentence(cell) {
        return !isShort(cell) && !cell.querySelector('code');
    };
    function findRightEdge(element) {
        return element.getBoundingClientRect().right;
    };
    function isCut(cell) {
        var edge = findRightEdge(cell);
        var isTooWide = cell.scrollWidth > cell.clientWidth + 1;
        return isTooWide || Array.from(cell.querySelectorAll('code')).some(function (code) {
            return findRightEdge(code) > edge;
        });
    };
    function findLeastWidth(table) {
        if (hasThreeColumns(table)) {
            return pixelsForThreeColumns;
        } else if (Array.from(table.querySelectorAll('td:first-child')).some(isSentence)) {
            return pixelsForSentences;
        } else {
            return 0;
        };
    };
    function foldTable(table) {
        table.classList.remove('fold');
        var isNarrow = table.offsetWidth < findLeastWidth(table);
        var isTight = Array.from(table.querySelectorAll('td, th')).some(isCut);
        return table.classList.toggle('fold', isNarrow || isTight);
    };
    function foldTables() {
        return tables.forEach(function (table) {
            return foldTable(table);
        });
    };
    function markBriefTable(table) {
        var isBrief = hasThreeColumns(table) && Array.from(table.querySelectorAll('td + td')).every(isShort);
        return table.classList.toggle('brief', isBrief);
    };
    tables.forEach(function (table) {
        return markBriefTable(table);
    });
    foldTables();
    window.addEventListener('resize', foldTables);
    return document.fonts.ready.then(foldTables);
})();
