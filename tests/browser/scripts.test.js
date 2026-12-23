/* Tests that no script fails and no file is missing on any page. */

import assert from "node:assert/strict";
import { test } from "node:test";

import { ALL_PAGES } from "./support/pages.js";
import { useSite } from "./support/site.js";

const site = useSite();

const collectFaults = async (name) => {
    const page = await site.browser.newPage();
    const faults = [];

    page.on("pageerror", (error) => faults.push(`${name}: ${error.message}`));

    page.on("response", (response) => {
        if (response.status() >= 400) {
            faults.push(`${name}: ${response.status()} for ${response.url()}`);
        }
    });

    await page.goto(`${site.server.address}/${name}`);
    await page.evaluate(() => scrollTo(0, document.documentElement.scrollHeight));
    await page.waitForTimeout(150);
    await page.close();

    return faults;
};

test("every page runs its scripts and finds its files", async () => {
    const faults = [];

    for (const name of ALL_PAGES) {
        faults.push(...await collectFaults(name));
    }

    assert.deepEqual(faults, []);
});
