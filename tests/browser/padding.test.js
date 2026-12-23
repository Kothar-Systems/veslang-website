/* Tests that text keeps away from the edge of its box, and that no box is empty at its end. */

import assert from "node:assert/strict";
import { test } from "node:test";

import { MAIN_PAGES } from "./support/pages.js";
import { checkPages, DESKTOP, PHONE, useSite } from "./support/site.js";

const site = useSite();

const PAGES = [...MAIN_PAGES, "guide/index.html", "guide/dma.html", "guide/practice.html"];

const findTightTexts = () => {
    const { selectText, listTextNodes, cutText, nameElement } = window.pageTools;
    const LEAST_GAP = 8;
    const LEAST_GAP_OF_CODE = 3;
    const LEAST_GAP_OF_PAGE = 16;

    const ground = getComputedStyle(document.documentElement).backgroundColor;

    const isBox = (element) => {
        const { backgroundColor, borderLeftWidth } = getComputedStyle(element);
        const hasGround = backgroundColor !== "rgba(0, 0, 0, 0)" && backgroundColor !== ground;

        return hasGround || parseFloat(borderLeftWidth) > 0;
    };

    const findBox = (element) => {
        if (!element || element === document.body) {
            return null;
        }

        return isBox(element) ? element : findBox(element.parentElement);
    };

    const findLeastGap = (box) => {
        if (box.matches("code, .best")) {
            return LEAST_GAP_OF_CODE;
        }

        return box.offsetWidth >= innerWidth - 2 ? LEAST_GAP_OF_PAGE : LEAST_GAP;
    };

    const isWrappedCode = (element) => (
        element.matches("code") && element.getClientRects().length > 1
    );

    const isElsewhere = (element) => (
        element.closest(".skip, .unseen, .top, .ln, .copy, select, dialog") !== null
    );

    const faults = [];

    for (const node of listTextNodes(document.body)) {
        const home = node.parentElement;
        const box = findBox(home);

        if (!box || isWrappedCode(home) || isElsewhere(home)) {
            continue;
        }

        const text = selectText(node).getBoundingClientRect();
        const edge = box.getBoundingClientRect();
        const gap = Math.min(text.left - edge.left, edge.right - text.right);

        if (gap < findLeastGap(box)) {
            const place = `${Math.round(gap)} pixels from the edge of ${nameElement(box)}`;

            faults.push(`${cutText(node.textContent)} stands ${place}`);
        }
    }

    return faults;
};

const findEmptyEnds = () => {
    const { isVisible, selectText, listTextNodes, nameElement } = window.pageTools;
    const MOST_EMPTY = 64;

    const findLastLine = (box) => Math.max(
        ...listTextNodes(box).map((node) => selectText(node).getBoundingClientRect().bottom),
    );

    /* Boxes that share their rows with others end where the longest of them ends. */
    const isAlone = (box) => box.closest(".proof, .tabs.many") === null;

    return [...document.querySelectorAll("main .code, main .beside")]
        .filter((box) => isAlone(box) && isVisible(box) && listTextNodes(box).length > 0)
        .map((box) => [box, box.getBoundingClientRect().bottom - findLastLine(box)])
        .filter(([, empty]) => empty > MOST_EMPTY)
        .map(([box, empty]) => `${nameElement(box)} ends with ${Math.round(empty)} empty pixels`);
};

test("text keeps away from the edge of its box", async () => {
    const faults = await checkPages(
        site, PAGES, [PHONE, DESKTOP], (page) => page.evaluate(findTightTexts),
    );

    assert.deepEqual(faults, []);
});

test("a box ends where its text ends", async () => {
    const faults = await checkPages(
        site, PAGES, [PHONE, DESKTOP], (page) => page.evaluate(findEmptyEnds),
    );

    assert.deepEqual(faults, []);
});
