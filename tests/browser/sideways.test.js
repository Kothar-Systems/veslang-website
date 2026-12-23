/* Tests that nothing scrolls sideways, on small phones and on very wide windows. */

import assert from "node:assert/strict";
import { test } from "node:test";

import { ALL_PAGES, MAIN_PAGES } from "./support/pages.js";
import { checkPages, PHONE, useSite } from "./support/site.js";

const site = useSite();

const SMALL_PHONE = { width: 320, height: 640 };
const ZOOMED_OUT = { width: 5760, height: 2169 };

const findWideBoxes = () => {
    const { cutText, nameElement } = window.pageTools;
    const boxes = [document.documentElement, ...document.querySelectorAll("pre, .scroll, .said")];

    return boxes
        .filter((box) => box.scrollWidth > box.clientWidth + 1 && box.clientWidth > 0)
        .filter((box) => getComputedStyle(box).overflowX !== "clip")
        .map((box) => `${nameElement(box)} with ${cutText(box.textContent)}`);
};

const findSidewaysBoxes = async (page) => {
    await page.evaluate(() => document.fonts.ready);

    return page.evaluate(findWideBoxes);
};

test("no page scrolls sideways on a phone", async () => {
    const faults = await checkPages(site, ALL_PAGES, [PHONE], findSidewaysBoxes);

    assert.deepEqual(faults, []);
});

test("the main pages fit the smallest phone and a page zoomed far out", async () => {
    const sizes = [SMALL_PHONE, ZOOMED_OUT];
    const faults = await checkPages(site, MAIN_PAGES, sizes, findSidewaysBoxes);

    assert.deepEqual(faults, []);
});
