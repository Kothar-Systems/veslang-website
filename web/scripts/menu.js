/* Closes the menu when its page is left, so going back finds the page and no open menu. */

addEventListener("pagehide", () => {
    const menu = document.getElementById("menu");

    if (menu.hidePopover) {
        menu.hidePopover();
    }
});
