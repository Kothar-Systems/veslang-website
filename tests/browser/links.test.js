/* Tests that a link or a button answers only where its words are. */

import assert from "node:assert/strict";
import { test } from "node:test";

import { MAIN_PAGES } from "./support/pages.js";
import { checkPages, DESKTOP, PHONE, useSite } from "./support/site.js";

const site = useSite();

const findFarAnswers = () => {
    const { isVisible, selectText, cutText } = window.pageTools;
    const MOST_SPARE = 24;

    const isPlain = (element) => {
        const { backgroundColor, borderTopWidth } = getComputedStyle(element);

        return backgroundColor === "rgba(0, 0, 0, 0)" && borderTopWidth === "0px";
    };

    const measureSpare = (element) => {
        const box = element.getBoundingClientRect();
        const text = selectText(element).getBoundingClientRect();

        return Math.max(text.left - box.left, box.right - text.right);
    };

    return [...document.querySelectorAll("a, button, label")]
        .filter((element) => isVisible(element) && element.textContent.trim())
        .filter((element) => !element.closest(".skip, .brand, dialog, .filters"))
        .filter((element) => isPlain(element) && measureSpare(element) > MOST_SPARE)
        .map((element) => `${cutText(element.textContent)} answers far from its words`);
};

test("a link answers only at its words", async () => {
    const pages = [...MAIN_PAGES, "guide/index.html"];
    const faults = await checkPages(
        site, pages, [PHONE, DESKTOP], (page) => page.evaluate(findFarAnswers),
    );

    assert.deepEqual(faults, []);
});
