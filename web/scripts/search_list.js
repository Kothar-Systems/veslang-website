(function () {
    function makeElement(tag, text) {
        var element = document.createElement(tag);
        element.textContent = text;
        return element;
    };
    function isCode(row) {
        return row.kind === 'call' || row.kind === 'word';
    };
    /** The title of the answer, and the page that it is on. */
    function makeHeading(row) {
        return [makeElement(isCode(row) ? 'code' : 'b', row.title), makeElement('i', row.page)];
    };
    function makeItem(search, row, words) {
        var item = document.createElement('li');
        var link = document.createElement('a');
        link.href = searchIndex.findAddress(row);
        search.writeRow(link, row, words);
        item.append(link);
        return item;
    };
    function makeEmptyItem(query) {
        var item = makeElement('li', 'Nothing on this site has “' + query + '”.');
        item.className = 'none';
        return item;
    };
    function listItems(search, query, words) {
        var rows = words.length ? searchIndex.findRows(query, words) : [];
        return words.length && !rows.length && searchIndex.isLoaded() ? [makeEmptyItem(query)] : rows.slice(0, search.mostRows).map(function (row) {
            return makeItem(search, row, words);
        });
    };
    function showAnswers(search) {
        var query = search.input.value.trim();
        var words = searchIndex.pickWords(query);
        var items = listItems(search, query, words);
        search.noteWords(words);
        search.chosen = -1;
        search.answers.innerHTML = '';
        items.forEach(function (item) {
            return search.answers.append(item);
        });
        return search.answers.scrollTop = 0;
    };
    function markLink(link) {
        link.classList.add('on');
        return link.scrollIntoView({ block : 'nearest' });
    };
    /** Goes round at both ends. Before the first step the place is -1. */
    function findNextPlace(chosen, step, count) {
        return chosen < 0 && step < 0 ? count - 1 : (chosen + step + count) % count;
    };
    function chooseAnswer(search, step) {
        var links = Array.from(search.answers.querySelectorAll('a'));
        var oldLink = links[search.chosen];
        if (oldLink) {
            oldLink.classList.remove('on');
        };
        if (links.length) {
            search.chosen = findNextPlace(search.chosen, step, links.length);
            return markLink(links[search.chosen]);
        };
    };
    function followAnswer(search) {
        var link = Array.from(search.answers.querySelectorAll('a'))[Math.max(search.chosen, 0)];
        if (link) {
            search.leave();
            return location.href = link.href;
        };
    };
    function findKeyAction(search, key) {
        switch (key) {
        case 'ArrowDown':
            return function () {
                return chooseAnswer(search, 1);
            };
        case 'ArrowUp':
            return function () {
                return chooseAnswer(search, -1);
            };
        case 'Enter':
            return function () {
                return followAnswer(search);
            };
        default:
            return null;
        };
    };
    function handleKey(search, event) {
        var action = findKeyAction(search, event.key);
        if (action) {
            event.preventDefault();
            return action();
        };
    };
    function handleClick(search, event) {
        return event.target.closest('a') ? search.leave() : null;
    };
    /** The index loads when the reader first comes to the field. */
    function joinField(search) {
        var show = function () {
            return showAnswers(search);
        };
        search.input.addEventListener('focus', function () {
            return searchIndex.loadRows(show);
        });
        search.input.addEventListener('input', show);
        search.input.addEventListener('keydown', function (event) {
            return handleKey(search, event);
        });
        return search.answers.addEventListener('click', function (event) {
            return handleClick(search, event);
        });
    };
    var searchList = { makeElement : makeElement,
                       makeHeading : makeHeading,
                       joinField : joinField,
                       showAnswers : showAnswers
                     };
    return window.searchList = searchList;
})();
