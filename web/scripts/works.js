(function () {
    var narrow = matchMedia('(max-width: 640px)');
    var groups = Array.from(document.querySelectorAll('.group'));
    function openLinkedGroup() {
        var name = decodeURIComponent(location.hash.slice(1));
        var target = document.getElementById(name);
        var group = target && target.closest('.group');
        if (group) {
            group.open = true;
            return target.scrollIntoView();
        };
    };
    function foldGroups() {
        groups.forEach(function (group) {
            return group.open = !narrow.matches;
        });
        return openLinkedGroup();
    };
    narrow.addEventListener('change', foldGroups);
    window.addEventListener('hashchange', openLinkedGroup);
    return foldGroups();
})();
