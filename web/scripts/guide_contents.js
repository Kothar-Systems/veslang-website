(function () {
    var contents = document.querySelector('.toc');
    var column = document.querySelector('.side');
    var currentLink = document.querySelector('.toc a[aria-current=\"page\"]');
    var narrow = matchMedia('(max-width: 1000px)');
    function placeContents() {
        contents.open = !narrow.matches;
        return currentLink && contents.open ? (column.scrollTop = currentLink.offsetTop - column.clientHeight / 3) : null;
    };
    function closeContents(event) {
        if (event.key === 'Escape' && narrow.matches && contents.open) {
            contents.open = false;
            return contents.querySelector('summary').focus();
        };
    };
    narrow.addEventListener('change', placeContents);
    contents.addEventListener('keydown', closeContents);
    return placeContents();
})();
