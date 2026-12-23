/* Tests the scenes of the front page and the numbers beside them. */

import assert from "node:assert/strict";
import { test } from "node:test";

import { hasClass, scrollToElement, useSite } from "./support/site.js";

const site = useSite();

test("a film loads when its scene comes near", async () => {
    const page = await site.openPage("index.html");

    await scrollToElement(page, "#boeing787");
    await page.waitForFunction(() => document.querySelector("#boeing787 video").src);
});

test("the menu stands on a picture and gets a ground over code", async () => {
    const page = await site.openPage("index.html");

    await scrollToElement(page, "#boeing787");
    await page.waitForTimeout(300);
    assert.ok(!(await hasClass(page, ".top", "over")));

    await scrollToElement(page, "#boeing787 .after");
    await page.waitForSelector("#boeing787.deep");
    assert.ok(await hasClass(page, ".top", "over"));
});

test("the counter runs while it is on the screen", async () => {
    const page = await site.openPage("index.html");
    const counter = "[data-reading=ticks]";

    await scrollToElement(page, "#boeing787");
    await page.waitForTimeout(600);
    const earlier = await page.textContent(counter);

    await page.waitForTimeout(400);
    const later = await page.textContent(counter);

    assert.notEqual(earlier, later);
});

test("the count of cars ends at the number of the recall", async () => {
    const page = await site.openPage("index.html");

    await scrollToElement(page, "#flash");

    await page.waitForFunction(
        () => document.querySelector("[data-reading=cars]").textContent === "134,951",
    );
});
