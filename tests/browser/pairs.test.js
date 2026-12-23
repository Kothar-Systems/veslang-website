/* Tests that boxes beside each other line up, whatever tab is open. */

import assert from "node:assert/strict";
import { test } from "node:test";

import { checkPages, DESKTOP, useSite } from "./support/site.js";

const site = useSite();

const findCrookedPairs = () => {
    const faults = [];

    const isOpen = (pane) => getComputedStyle(pane).visibility === "visible";

    /* The heights where a box begins, where its code begins, where its verdict begins and its end. */
    const listEdges = (tabs) => {
        const pane = [...tabs.querySelectorAll(":scope > .pane")].find(isOpen);
        const code = pane.querySelector(".code");
        const [first, last] = [code.firstElementChild, code.lastElementChild];

        return [
            tabs.getBoundingClientRect().top,
            first.getBoundingClientRect().top,
            last.getBoundingClientRect().top,
            code.getBoundingClientRect().bottom,
        ].map(Math.round);
    };

    const checkPair = (pair, name) => {
        const [left, right] = [...pair.children].map((tabs) => listEdges(tabs).join(" "));

        if (left !== right) {
            faults.push(`${name}: ${left} beside ${right}`);
        }
    };

    for (const pair of document.querySelectorAll(".pair.proof")) {
        const name = pair.closest("section").id;

        checkPair(pair, name);

        for (const choice of pair.querySelectorAll("input")) {
            choice.click();
            checkPair(pair, `${name} with ${choice.id}`);
        }
    }

    return faults;
};

test("boxes beside each other line up", async () => {
    const faults = await checkPages(
        site, ["index.html", "why.html"], [DESKTOP], (page) => page.evaluate(findCrookedPairs),
    );

    assert.deepEqual(faults, []);
});
