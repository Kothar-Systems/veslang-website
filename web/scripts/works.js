/* Folds the groups on a narrow screen and opens the one a link points into. */

(() => {
    const narrow = matchMedia("(max-width: 640px)");
    const groups = [...document.querySelectorAll(".group")];

    const openLinkedGroup = () => {
        const target = document.getElementById(decodeURIComponent(location.hash.slice(1)));
        const group = target?.closest(".group");

        if (group) {
            group.open = true;
            target.scrollIntoView();
        }
    };

    const foldGroups = () => {
        for (const group of groups) {
            group.open = !narrow.matches;
        }

        openLinkedGroup();
    };

    narrow.addEventListener("change", foldGroups);
    addEventListener("hashchange", openLinkedGroup);

    foldGroups();
})();
