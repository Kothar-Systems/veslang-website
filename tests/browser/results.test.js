/* Tests the list of every benchmark result. */

import assert from "node:assert/strict";
import { test } from "node:test";

import { useSite } from "./support/site.js";

const site = useSite();

const ROWS = "#index tbody tr";

const countRows = (page) => page.locator(ROWS).count();

const readColumn = (page, place) => page.$$eval(
    `${ROWS} td:nth-child(${place})`,
    (cells) => cells.map((cell) => cell.textContent),
);

test("words and lists narrow the results down", async () => {
    const page = await site.openPage("results.html");

    await page.fill("#search", "sha-256");
    await page.selectOption("#language", "Rust");

    assert.deepEqual([...new Set(await readColumn(page, 1))], ["SHA-256"]);
    assert.deepEqual([...new Set(await readColumn(page, 3))], ["Rust"]);
});

test("the address keeps what a reader asked for", async () => {
    const page = await site.openPage("results.html?q=sha-256&language=Rust");

    assert.equal(await page.inputValue("#search"), "sha-256");
    assert.deepEqual([...new Set(await readColumn(page, 3))], ["Rust"]);
});

test("a click on a column sorts by it", async () => {
    const page = await site.openPage("results.html");

    await page.click("button[data-key=bytes]");

    const sizes = (await readColumn(page, 5)).map((text) => parseInt(text.replace(/,/g, ""), 10));
    const sorted = [...sizes].sort((first, second) => first - second);

    assert.deepEqual(sizes, sorted);
});

test("more rows come with a click", async () => {
    const page = await site.openPage("results.html");
    const rowsBefore = await countRows(page);

    await page.click("#more");

    assert.ok(await countRows(page) > rowsBefore);
});
