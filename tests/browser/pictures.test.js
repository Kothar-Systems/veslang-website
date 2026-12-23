/* Tests that each picture is there, has a size and is not stretched. */

import assert from "node:assert/strict";
import { test } from "node:test";

import { DESKTOP, PHONE, useSite } from "./support/site.js";

const site = useSite();

const PAGES = ["index.html", "why.html", "targets.html"];

/* The originals of the plane and the server give no more pixels for a screen of high density. */
const MOST_STRETCH = 1.5;

const findPictureFaults = async (mostStretch) => {
    const faults = [];

    for (const picture of document.querySelectorAll("main img")) {
        picture.scrollIntoView({ block: "center" });
        await picture.decode().catch(() => {});

        const name = picture.currentSrc.split("/").pop();
        const { width, height } = picture.getBoundingClientRect();

        if (!picture.naturalWidth || width < 5 || height < 5) {
            faults.push(`${name || picture.alt} is missing or has no size`);
            continue;
        }

        const pixels = await createImageBitmap(picture);
        const stretch = Math.max(width / pixels.width, height / pixels.height);

        if (stretch > mostStretch) {
            faults.push(`${name} is stretched ${stretch.toFixed(2)} times`);
        }
    }

    return faults;
};

test("each picture is there and sharp", async () => {
    const faults = [];

    for (const viewport of [PHONE, DESKTOP]) {
        for (const name of PAGES) {
            const page = await site.openPage(name, { viewport, reducedMotion: "reduce" });
            const found = await page.evaluate(findPictureFaults, MOST_STRETCH);

            faults.push(...found.map((fault) => `${name} at ${viewport.width}: ${fault}`));
            await page.close();
        }
    }

    assert.deepEqual(faults, []);
});
