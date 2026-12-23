/* Tests that nothing on a page jumps while it loads or while a reader scrolls. */

import assert from "node:assert/strict";
import { test } from "node:test";

import { DESKTOP, PHONE, useSite } from "./support/site.js";

const site = useSite();

const PAGES = ["index.html", "why.html", "benchmarks.html", "guide/dma.html", "guide/proofs.html"];

/* A score of layout shift that a reader can't see. */
const LARGEST_SHIFT = 0.01;

const FONT_DELAY = 1000;

const recordShifts = () => {
    window.shiftScore = 0;

    new PerformanceObserver((list) => {
        for (const entry of list.getEntries()) {
            window.shiftScore += entry.value;
        }
    }).observe({ type: "layout-shift", buffered: true });
};

const holdFonts = (page) =>
    page.route("**/*.woff2", async (route) => {
        await new Promise((resolve) => setTimeout(resolve, FONT_DELAY));
        await route.continue();
    });

const measureLateFonts = async (name) => {
    const page = await site.browser.newPage({ viewport: DESKTOP });

    await holdFonts(page);
    await page.addInitScript(recordShifts);
    await page.goto(`${site.server.address}/${name}`);
    await page.evaluate(() => document.fonts.ready);
    await page.waitForTimeout(250);

    const score = await page.evaluate(() => window.shiftScore);

    await page.close();

    return score;
};

/* A visitor whose browser has the fonts from an earlier page. */
const openVisit = async (viewport) => {
    const visit = await site.browser.newContext({ viewport });
    const page = await visit.newPage();

    await page.goto(`${site.server.address}/index.html`);
    await page.evaluate(() => document.fonts.ready);
    await page.close();

    return visit;
};

const measureShifts = async (visit, name) => {
    const page = await visit.newPage();

    await page.addInitScript(recordShifts);
    await page.goto(`${site.server.address}/${name}`);

    for (const share of [0.25, 0.5, 0.75, 1]) {
        await page.evaluate((part) => {
            scrollTo(0, part * document.documentElement.scrollHeight);
        }, share);

        await page.waitForTimeout(250);
    }

    const score = await page.evaluate(() => window.shiftScore);

    await page.close();

    return score;
};

test("nothing jumps while a page loads and scrolls", async () => {
    const faults = [];

    for (const viewport of [PHONE, DESKTOP]) {
        const visit = await openVisit(viewport);

        for (const name of PAGES) {
            const score = await measureShifts(visit, name);

            if (score > LARGEST_SHIFT) {
                faults.push(`${name} at ${viewport.width} shifts by ${score.toFixed(3)}`);
            }
        }

        await visit.close();
    }

    assert.deepEqual(faults, []);
});

test("no text jumps when the fonts come late", async () => {
    const faults = [];

    for (const name of PAGES) {
        const score = await measureLateFonts(name);

        if (score > LARGEST_SHIFT) {
            faults.push(`${name} shifts by ${score.toFixed(3)}`);
        }
    }

    assert.deepEqual(faults, []);
});
