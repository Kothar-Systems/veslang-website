/* The pages that the tests open. */

import { readdirSync } from "node:fs";
import { join } from "node:path";

import { SITE_FOLDER } from "./server.js";

const listFolder = (folder) => readdirSync(join(SITE_FOLDER, folder))
    .filter((name) => name.endsWith(".html"))
    .map((name) => join(folder, name));

/* The links of this page start at the root of GitHub Pages, so it has no styles here. */
const MISSING_PAGE = "404.html";

export const MAIN_PAGES = listFolder(".").filter((name) => name !== MISSING_PAGE);
export const GUIDE_PAGES = listFolder("guide");
export const RESULT_PAGES = listFolder("results");
export const ALL_PAGES = [...MAIN_PAGES, ...GUIDE_PAGES, ...RESULT_PAGES];
