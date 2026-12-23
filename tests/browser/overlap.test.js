/* Tests that no text lies on another one and nothing leaves the side of the page. */

import assert from "node:assert/strict";
import { test } from "node:test";

import { MAIN_PAGES } from "./support/pages.js";
import { checkPages, DESKTOP, PHONE, useSite } from "./support/site.js";

const site = useSite();

const PAGES = [...MAIN_PAGES, "guide/index.html", "guide/dma.html", "guide/registers.html"];
const TABLET = { width: 1000, height: 800 };

const findOverlaps = () => {
    const { isVisible, selectText, listTextNodes, cutText, nameElement } = window.pageTools;
    const LEAST_WIDTH = 3;
    const LEAST_HEIGHT = 5;

    const listTexts = () => listTextNodes(document.body)
        .filter((node) => !node.parentElement.closest("pre, .copy, .skip, .unseen, .toc, dialog"))
        .flatMap((node) => [...selectText(node).getClientRects()].map((box) => ({
            box,
            home: node.parentElement,
            name: cutText(node.textContent),
        })));

    const listControls = () => [...document.querySelectorAll("button, input, .button, pre")]
        .filter((element) => isVisible(element) && !element.closest(".copy, dialog"))
        .map((element) => ({
            box: element.getBoundingClientRect(),
            home: element,
            name: nameElement(element),
        }));

    const isNested = (first, second) => (
        first.home.contains(second.home) || second.home.contains(first.home)
    );

    const isOverlapping = (first, second) => {
        const right = Math.min(first.box.right, second.box.right);
        const left = Math.max(first.box.left, second.box.left);
        const bottom = Math.min(first.box.bottom, second.box.bottom);
        const top = Math.max(first.box.top, second.box.top);

        return right - left > LEAST_WIDTH && bottom - top > LEAST_HEIGHT;
    };

    const pieces = [...listTexts(), ...listControls()];
    const faults = [];

    for (const [place, first] of pieces.entries()) {
        for (const second of pieces.slice(place + 1)) {
            if (!isNested(first, second) && isOverlapping(first, second)) {
                faults.push(`${first.name} lies on ${second.name}`);
            }
        }
    }

    return faults;
};

const findTextOffPage = () => {
    const { selectText, listTextNodes, cutText } = window.pageTools;

    return listTextNodes(document.body)
        .filter((node) => !node.parentElement.closest(".skip, .unseen, dialog"))
        .filter((node) => {
            const { left, right } = selectText(node).getBoundingClientRect();

            return left < -1 || right > innerWidth + 1;
        })
        .map((node) => `${cutText(node.textContent)} leaves the page`);
};

test("no text lies on another one", async () => {
    const faults = await checkPages(
        site, PAGES, [PHONE, TABLET, DESKTOP], (page) => page.evaluate(findOverlaps),
    );

    assert.deepEqual(faults, []);
});

test("no text leaves the page", async () => {
    const faults = await checkPages(
        site, PAGES, [PHONE, DESKTOP], (page) => page.evaluate(findTextOffPage),
    );

    assert.deepEqual(faults, []);
});
