/* A button on each listing that copies its text. */

(() => {
    if (!navigator.clipboard) {
        return;
    }

    const addButton = (listing) => {
        const button = document.createElement("button");
        button.type = "button";
        button.className = "copy";
        button.textContent = "Copy";

        button.addEventListener("click", async () => {
            const lines = [...listing.querySelectorAll(":scope > pre .ln")];
            const text = lines.map((line) => line.textContent.replace(/\n$/, "")).join("\n");
            await navigator.clipboard.writeText(`${text}\n`);
            button.textContent = "Copied";
            setTimeout(() => (button.textContent = "Copy"), 1500);
        });

        listing.append(button);
    };

    document.querySelectorAll("figure.code:not(.output)").forEach(addButton);
})();
