/* Tests the sky and the switch that stops all motion. */

import assert from "node:assert/strict";
import { test } from "node:test";

import { hasClass, useSite } from "./support/site.js";

const site = useSite();

test("the stars appear", async () => {
    const page = await site.openPage("index.html");

    await page.waitForSelector("#stars.ready");
});

test("the switch stops the motion and keeps it stopped after a reload", async () => {
    const page = await site.openPage("index.html");

    await page.click(".halt");
    assert.equal(await page.textContent(".halt"), "Start the motion");
    assert.ok(await hasClass(page, "html", "halted"));

    await page.reload();
    await page.waitForFunction(() => document.documentElement.classList.contains("halted"));

    await page.click(".halt");
    assert.equal(await page.textContent(".halt"), "Stop the motion");
    assert.ok(!(await hasClass(page, "html", "halted")));
});
