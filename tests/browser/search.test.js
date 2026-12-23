/* Tests the search of the whole site. */

import assert from "node:assert/strict";
import { test } from "node:test";

import { useSite } from "./support/site.js";

const site = useSite();

const findTitles = async (page, words) => {
    await page.fill("#find", words);
    await page.waitForSelector("#found li");

    return page.$$eval(
        "#found a > :first-child",
        (titles) => titles.map((title) => title.textContent),
    );
};

const ANSWERS = {
    "GPIO::high": "GPIO::high",
    "V0501": "V0501",
    "if": "when",
    "how do I wait": "Waiting on hardware",
    "enum": "Choices",
};

test("the first answer is the one a reader wants", async () => {
    const page = await site.openPage("guide/dma.html");

    await page.click(".search-button");

    for (const [words, title] of Object.entries(ANSWERS)) {
        const titles = await findTitles(page, words);

        assert.equal(titles[0], title, `for ${words}`);
    }
});

test("it says so when nothing matches", async () => {
    const page = await site.openPage("index.html");

    await page.click(".search-button");
    await page.fill("#find", "qqzzy");
    await page.waitForSelector("#found .none");
});

test("the slash opens it, Enter follows an answer and Escape closes it", async () => {
    const page = await site.openPage("why.html");

    await page.keyboard.press("/");
    await findTitles(page, "GPIO::high");
    await page.keyboard.press("Enter");
    await page.waitForURL(/calls-chips\.html#gpio/);

    await page.keyboard.press("/");
    await page.waitForSelector("#site-search[open]");
    await page.keyboard.press("Escape");
    await page.waitForSelector("#site-search:not([open])", { state: "attached" });
});
