/* Opens the contents beside a chapter on a wide screen and scrolls to the reader's place. */

(() => {
    const contents = document.querySelector(".toc");
    const column = document.querySelector(".side");
    const currentLink = document.querySelector('.toc a[aria-current="page"]');
    const narrow = matchMedia("(max-width: 800px)");

    const placeContents = () => {
        contents.open = !narrow.matches;

        if (currentLink && contents.open) {
            column.scrollTop = currentLink.offsetTop - column.clientHeight / 3;
        }
    };

    const closeContents = (event) => {
        if (event.key === "Escape" && narrow.matches && contents.open) {
            contents.open = false;
            contents.querySelector("summary").focus();
        }
    };

    narrow.addEventListener("change", placeContents);
    contents.addEventListener("keydown", closeContents);

    placeContents();
})();
