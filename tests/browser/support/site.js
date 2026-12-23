/* Opens pages of the site in a browser. */

import { after, before } from "node:test";
import { fileURLToPath } from "node:url";

import { chromium } from "playwright";

import { startServer } from "./server.js";

const PAGE_TOOLS = fileURLToPath(new URL("./page_tools.js", import.meta.url));

/* Draws WebGL without a graphics chip, as a build server has none. */
const BROWSER_FLAGS = ["--use-angle=swiftshader", "--enable-unsafe-swiftshader"];

export const DESKTOP = { width: 1350, height: 800 };
export const PHONE = { width: 390, height: 844 };

export const useSite = () => {
    const site = {};

    before(async () => {
        site.server = await startServer();
        site.browser = await chromium.launch({
            executablePath: process.env.CHROMIUM,
            args: BROWSER_FLAGS,
        });
    });

    after(async () => {
        await site.browser.close();
        site.server.close();
    });

    site.openPage = async (name, options = {}) => {
        const page = await site.browser.newPage({ viewport: DESKTOP, ...options });

        await page.addInitScript({ path: PAGE_TOOLS });
        await page.goto(`${site.server.address}/${name}`);

        return page;
    };

    return site;
};

export const scrollToElement = (page, selector) => page.evaluate((wanted) => {
    const { top } = document.querySelector(wanted).getBoundingClientRect();

    scrollTo(0, top + scrollY);
}, selector);

export const hasClass = (page, selector, name) => page.evaluate(
    ([wanted, word]) => document.querySelector(wanted).classList.contains(word),
    [selector, name],
);

/* Gives the faults that a check finds on each page at each size of window. */
export const checkPages = async (site, names, sizes, findFaults) => {
    const faults = [];

    for (const size of sizes) {
        for (const name of names) {
            const page = await site.openPage(name, { viewport: size, reducedMotion: "reduce" });
            const found = await findFaults(page);

            faults.push(...found.map((fault) => `${name} at ${size.width}: ${fault}`));
            await page.close();
        }
    }

    return faults;
};
