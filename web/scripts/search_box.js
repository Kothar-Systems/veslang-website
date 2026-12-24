(function () {
    var lettersShown = 150;
    var box = document.getElementById('site-search');
    var openButton = document.querySelector('.search-button');
    var input = document.getElementById('find');
    var hints = document.getElementById('hints');
    var sideInput = document.getElementById('side-find');
    /** Where to start, so that the first word stands in what is shown. */
    function findCut(text, words) {
        var found = Math.max(0, text.toLowerCase().indexOf(words[0]));
        return found < 60 ? 0 : text.lastIndexOf(' ', found - 30) + 1;
    };
    function cutText(text, words) {
        var start = findCut(text, words);
        return (start ? '… ' : '') + text.slice(start, start + lettersShown);
    };
    function writeRow(link, row, words) {
        link.append.apply(link, searchList.makeHeading(row));
        return link.append(searchList.makeElement('span', cutText(row.text, words)));
    };
    function noteWords(words) {
        return hints.hidden = words.length > 0;
    };
    function closeBox() {
        return box.close();
    };
    var search = { input : input,
                   answers : document.getElementById('found'),
                   mostRows : 30,
                   writeRow : writeRow,
                   noteWords : noteWords,
                   leave : closeBox
                 };
    function openBox() {
        box.showModal();
        return input.select();
    };
    function isDrawn(element) {
        return element.offsetWidth > 0;
    };
    /** A wide page of the guide has a field in its side and no button. */
    function startSearch() {
        return isDrawn(openButton) ? openBox() : sideInput.focus();
    };
    function isTyping() {
        return document.activeElement.matches('input, textarea, select');
    };
    function isShortcut(event) {
        return event.key === '/' && !isTyping() || event.key.toLowerCase() === 'k' && (event.ctrlKey || event.metaKey);
    };
    function handleShortcut(event) {
        if (isShortcut(event) && !box.open) {
            event.preventDefault();
            return startSearch();
        };
    };
    function handleClick(event) {
        return event.target === box || event.target.closest('.close') ? closeBox() : null;
    };
    function useHint(event) {
        var hint = event.target.closest('button');
        if (hint) {
            input.value = hint.textContent;
            input.focus();
            return searchList.showAnswers(search);
        };
    };
    searchList.joinField(search);
    openButton.addEventListener('click', openBox);
    box.addEventListener('click', handleClick);
    hints.addEventListener('click', useHint);
    return document.addEventListener('keydown', handleShortcut);
})();
