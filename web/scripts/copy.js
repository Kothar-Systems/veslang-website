/* A button on each listing that copies its text. */

(() => {
    if (!navigator.clipboard) {
        return;
    }

    const readListing = (listing) => {
        const lines = [...listing.querySelectorAll(":scope > pre .ln")];
        const text = lines.map((line) => line.textContent.replace(/\n$/, "")).join("\n");

        return `${text}\n`;
    };

    const confirmCopy = (button) => {
        button.textContent = "Copied";
        setTimeout(() => (button.textContent = "Copy"), 1500);
    };

    const addButton = (listing) => {
        const button = document.createElement("button");

        button.type = "button";
        button.className = "copy";
        button.textContent = "Copy";

        button.addEventListener("click", async () => {
            await navigator.clipboard.writeText(readListing(listing));
            confirmCopy(button);
        });

        listing.append(button);
    };

    document.querySelectorAll("figure.code:not(.output)").forEach(addButton);
})();
