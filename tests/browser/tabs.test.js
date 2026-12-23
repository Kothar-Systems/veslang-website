/* Tests that a tab shows its pane and leaves the page as tall as it was. */

import assert from "node:assert/strict";
import { test } from "node:test";

import { MAIN_PAGES } from "./support/pages.js";
import { checkPages, DESKTOP, PHONE, useSite } from "./support/site.js";

const site = useSite();

const PAGES = [...MAIN_PAGES, "guide/dma.html", "results/pid.html"];

const findTabFaults = () => {
    const findHeight = () => document.documentElement.scrollHeight;

    const firstHeight = findHeight();
    const faults = [];

    for (const tabs of document.querySelectorAll(".tabs")) {
        const choices = [...tabs.querySelectorAll(":scope > input")];
        const panes = [...tabs.querySelectorAll(":scope > .pane")];

        for (const [place, choice] of choices.entries()) {
            choice.click();

            if (Math.abs(findHeight() - firstHeight) > 1) {
                faults.push(`${choice.id} moves the page by ${findHeight() - firstHeight}`);
            }

            if (getComputedStyle(panes[place]).visibility !== "visible") {
                faults.push(`${choice.id} shows nothing`);
            }
        }
    }

    return faults;
};

test("each tab shows its pane and moves nothing", async () => {
    const faults = await checkPages(
        site, PAGES, [PHONE, DESKTOP], (page) => page.evaluate(findTabFaults),
    );

    assert.deepEqual(faults, []);
});
