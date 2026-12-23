/* Tests that each bar of a chart is as long as the number beside it. */

import assert from "node:assert/strict";
import { test } from "node:test";

import { MAIN_PAGES, RESULT_PAGES } from "./support/pages.js";
import { checkPages, DESKTOP, PHONE, useSite } from "./support/site.js";

const site = useSite();

const findBarFaults = () => {
    const BYTES = { bytes: 1, KB: 1000, MB: 1_000_000 };

    /* The numbers are rounded, and the smallest bar keeps a width that a reader can see. */
    const MOST_DIFFERENCE = 0.04;

    const readValue = (line) => {
        const text = line.querySelector("b").textContent;
        const unit = line.querySelector(".unit").textContent;

        return parseFloat(text.replace(/,/g, "")) * (BYTES[unit] ?? 1);
    };

    const measureChart = (chart) => {
        const bars = [...chart.querySelectorAll(".line")].map((line) => ({
            name: line.querySelector("p").textContent,
            value: readValue(line),
            width: line.querySelector("i").getBoundingClientRect().width,
        }));

        const mostValue = Math.max(...bars.map((bar) => bar.value));
        const mostWidth = Math.max(...bars.map((bar) => bar.width));

        return bars.map((bar) => ({
            name: bar.name,
            valueShare: bar.value / mostValue,
            widthShare: bar.width / mostWidth,
        }));
    };

    const isWrong = ({ valueShare, widthShare }) => (
        Math.abs(valueShare - widthShare) > MOST_DIFFERENCE
    );

    return [...document.querySelectorAll(".bars")]
        .filter((chart) => chart.offsetWidth > 0)
        .flatMap((chart) => measureChart(chart).filter(isWrong))
        .map(({ name, valueShare, widthShare }) => {
            const share = valueShare.toFixed(2);

            return `${name} is ${share} of the largest, and its bar is ${widthShare.toFixed(2)}`;
        });
};

test("a bar is as long as its number", async () => {
    const pages = [...MAIN_PAGES, ...RESULT_PAGES];
    const faults = await checkPages(
        site, pages, [PHONE, DESKTOP], (page) => page.evaluate(findBarFaults),
    );

    assert.deepEqual(faults, []);
});
