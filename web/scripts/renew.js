(function () {
    var mark = 'renewed';
    function reloadPage(answer) {
        if (answer.ok) {
            sessionStorage.setItem(mark, 'yes');
            return location.reload();
        };
    };
    function renewPage(event) {
        var isPicture = event.target.tagName === 'IMG';
        var isRenewed = sessionStorage.getItem(mark);
        return isPicture && !isRenewed ? fetch(location.href, { cache : 'no-store' }).then(reloadPage)['catch'](function () {
            return null;
        }) : null;
    };
    return window.addEventListener('error', renewPage, true);
})();
