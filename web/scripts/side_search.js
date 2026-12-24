(function () {
    var side = document.querySelector('.side');
    var input = document.getElementById('side-find');
    function writeRow(link, row) {
        return link.append.apply(link, searchList.makeHeading(row));
    };
    function noteWords(words) {
        return side.classList.toggle('seeking', words.length > 0);
    };
    /** The page may stay the same, so the contents come back. */
    function leave() {
        input.value = '';
        return side.classList.remove('seeking');
    };
    function handleEscape(event) {
        if (event.key === 'Escape' && input.value) {
            event.preventDefault();
            return leave();
        };
    };
    input.addEventListener('keydown', handleEscape);
    return searchList.joinField({ input : input,
                                  answers : document.getElementById('side-found'),
                                  mostRows : 14,
                                  writeRow : writeRow,
                                  noteWords : noteWords,
                                  leave : leave
                                });
})();
