/* Folds the groups on a narrow screen and opens the one a link points into. */

(() => {
    const narrow = matchMedia("(max-width: 640px)");
    const groups = [...document.querySelectorAll(".group")];
    const place = () => document.getElementById(decodeURIComponent(location.hash.slice(1)));

    const aim = () => {
        const group = place()?.closest(".group");

        if (group) {
            group.open = true;
            place().scrollIntoView();
        }
    };

    const fold = () => {
        for (const group of groups) {
            group.open = !narrow.matches;
        }

        aim();
    };

    narrow.addEventListener("change", fold);
    addEventListener("hashchange", aim);
    fold();
})();
