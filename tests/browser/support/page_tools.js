/* What the checks of the layout need inside a page. */

window.pageTools = (() => {
    const CLOSED = "details:not([open]) > :not(summary)";

    const isVisible = (element) => {
        const style = getComputedStyle(element);
        const isShown = style.visibility !== "hidden" && style.display !== "none";

        return isShown && Number(style.opacity) > 0.05 && !element.closest(`[hidden], ${CLOSED}`);
    };

    const selectText = (node) => {
        const range = document.createRange();

        range.selectNodeContents(node);

        return range;
    };

    const listTextNodes = (root) => {
        const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
        const nodes = [];

        while (walker.nextNode()) {
            const { currentNode } = walker;

            if (currentNode.textContent.trim() && isVisible(currentNode.parentElement)) {
                nodes.push(currentNode);
            }
        }

        return nodes;
    };

    const cutText = (text) => text.trim().replace(/\s+/g, " ").slice(0, 30);

    const nameElement = (element) => {
        const [firstClass] = element.classList;

        return element.tagName.toLowerCase() + (firstClass ? `.${firstClass}` : "");
    };

    return { isVisible, selectText, listTextNodes, cutText, nameElement };
})();
