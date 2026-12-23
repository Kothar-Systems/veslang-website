/* Tests the smaller moving parts: charts, groups, folds, answers and copying. */

import assert from "node:assert/strict";
import { test } from "node:test";

import { PHONE, scrollToElement, useSite } from "./support/site.js";

const site = useSite();

test("the bars of a chart run when it comes into view", async () => {
    const page = await site.openPage("benchmarks.html");

    await scrollToElement(page, ".bars");
    await page.waitForSelector(".bars.run");
});

test("a link opens its group on a phone", async () => {
    const page = await site.openPage("works.html#secrets", { viewport: PHONE });

    await page.waitForSelector("#secrets[open]");
    assert.equal(await page.locator(".group[open]").count(), 1);
});

test("an answer of the practice page opens", async () => {
    const page = await site.openPage("guide/practice.html");
    const answer = page.locator(".answer").first();

    await answer.locator("summary").click();
    await answer.locator("p").waitFor({ state: "visible" });
});

test("the button copies a listing as it stands", async () => {
    const page = await site.openPage("guide/start.html");
    const listing = page.locator("figure.code:has(.copy)").first();

    await page.context().grantPermissions(["clipboard-read", "clipboard-write"]);
    await listing.locator(".copy").click();
    await page.waitForFunction(() => document.querySelector(".copy").textContent === "Copied");

    const copied = await page.evaluate(() => navigator.clipboard.readText());
    const shown = await listing.locator("pre").first().textContent();

    assert.equal(copied.trim(), shown.trim());
});
