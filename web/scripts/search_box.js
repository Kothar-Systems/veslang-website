(function () {
    var indexAddress = document.currentScript.dataset.index;
    var rootAddress = document.currentScript.dataset.up;
    var lettersShown = 150;
    var box = document.getElementById('site-search');
    var openButton = document.querySelector('.search-button');
    var input = document.getElementById('find');
    var answers = document.getElementById('found');
    var hints = document.getElementById('hints');
    var state = { isAsked : false, chosen : -1 };
    /** Where to start, so that the first word stands in what is shown. */
    function findCut(text, words) {
        var found = Math.max(0, text.toLowerCase().indexOf(words[0]));
        return found < 60 ? 0 : text.lastIndexOf(' ', found - 30) + 1;
    };
    function cutText(text, words) {
        var start = findCut(text, words);
        return (start ? '… ' : '') + text.slice(start, start + lettersShown);
    };
    function makeElement(tag, text) {
        var element = document.createElement(tag);
        element.textContent = text;
        return element;
    };
    function makeItem(row, words) {
        var item = document.createElement('li');
        var link = document.createElement('a');
        link.href = rootAddress + row.link;
        link.append(makeElement(row.kind === 'call' ? 'code' : 'b', row.title), makeElement('i', row.page), makeElement('span', cutText(row.text, words)));
        item.append(link);
        return item;
    };
    function makeEmptyItem(query) {
        var item = makeElement('li', 'Nothing on this site has “' + query + '”.');
        item.className = 'none';
        return item;
    };
    function listItems(query, words) {
        var rows = words.length ? searchIndex.findRows(query, words) : [];
        return words.length && !rows.length && searchIndex.isLoaded() ? [makeEmptyItem(query)] : rows.map(function (row) {
            return makeItem(row, words);
        });
    };
    function showAnswers() {
        var query = input.value.trim();
        var words = searchIndex.pickWords(query);
        var items = listItems(query, words);
        state.chosen = -1;
        hints.hidden = words.length > 0;
        answers.innerHTML = '';
        items.forEach(function (item) {
            return answers.append(item);
        });
        return answers.scrollTop = 0;
    };
    function markLink(link) {
        link.classList.add('on');
        return link.scrollIntoView({ block : 'nearest' });
    };
    function chooseAnswer(step) {
        var links = Array.from(answers.querySelectorAll('a'));
        var count = links.length;
        var oldLink = links[state.chosen];
        if (oldLink) {
            oldLink.classList.remove('on');
        };
        if (count) {
            state.chosen = (state.chosen + step + count) % count;
            return markLink(links[state.chosen]);
        };
    };
    function followAnswer() {
        var link = Array.from(answers.querySelectorAll('a'))[Math.max(state.chosen, 0)];
        if (link) {
            box.close();
            return location.href = link.href;
        };
    };
    function openBox() {
        if (!state.isAsked) {
            state.isAsked = true;
            searchIndex.loadRows(indexAddress, showAnswers);
        };
        box.showModal();
        return input.select();
    };
    function findKeyAction(key) {
        switch (key) {
        case 'ArrowDown':
            return function () {
                return chooseAnswer(1);
            };
        case 'ArrowUp':
            return function () {
                return chooseAnswer(-1);
            };
        case 'Enter':
            return followAnswer;
        default:
            return null;
        };
    };
    function handleKey(event) {
        var action = findKeyAction(event.key);
        if (action) {
            event.preventDefault();
            return action();
        };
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
            return openBox();
        };
    };
    function handleClick(event) {
        return event.target === box || event.target.closest('#found a, .close') ? box.close() : null;
    };
    function useHint(event) {
        var hint = event.target.closest('button');
        if (hint) {
            input.value = hint.textContent;
            input.focus();
            return showAnswers();
        };
    };
    openButton.addEventListener('click', openBox);
    input.addEventListener('input', showAnswers);
    input.addEventListener('keydown', handleKey);
    box.addEventListener('click', handleClick);
    hints.addEventListener('click', useHint);
    return document.addEventListener('keydown', handleShortcut);
})();
