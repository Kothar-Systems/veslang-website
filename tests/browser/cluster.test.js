/* Tests the boards that take over from each other. */

import assert from "node:assert/strict";
import { test } from "node:test";

import { useSite } from "./support/site.js";

const site = useSite();

const readTexts = (page, selector) => page.$$eval(
    selector,
    (elements) => elements.map((element) => element.textContent),
);

test("a second board takes over the motor", async () => {
    const page = await site.openPage("ecosystem.html");

    await page.click(".board >> nth=0 >> button");
    await page.waitForFunction(() => document.querySelectorAll(".news li").length === 2);

    assert.deepEqual(await readTexts(page, ".news li"), [
        "Board 0 lost its power.",
        "after 450 ms Board 1 drives the motor now.",
    ]);

    assert.deepEqual(await readTexts(page, ".load"), [
        "no power",
        "busy 80 % of the time",
        "busy 40 % of the time",
    ]);
});

test("the last board stops the motor", async () => {
    const page = await site.openPage("ecosystem.html");

    await page.click(".board >> nth=0 >> button");
    await page.waitForTimeout(1000);
    await page.click(".board >> nth=1 >> button");
    await page.waitForTimeout(1500);

    const news = await readTexts(page, ".news li");

    assert.ok(news.some((line) => line.includes("Only one board is left")), news.join(" / "));
});
