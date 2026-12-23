(function () {
    function closeMenu() {
        var menu = document.getElementById('menu');
        return menu.hidePopover ? menu.hidePopover() : null;
    };
    return window.addEventListener('pagehide', closeMenu);
})();
