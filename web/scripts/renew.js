/* Loads the page again when one of its pictures is gone, since the tab then holds an older page. */

(() => {
    const MARK = "renewed";

    const renewPage = async (event) => {
        if (event.target.tagName !== "IMG" || sessionStorage.getItem(MARK)) {
            return;
        }

        const answer = await fetch(location.href, { cache: "no-store" }).catch(() => null);

        if (answer?.ok) {
            sessionStorage.setItem(MARK, "yes");
            location.reload();
        }
    };

    addEventListener("error", renewPage, true);
})();
