/* Serves the built site from a free port. */

import { createReadStream } from "node:fs";
import { stat } from "node:fs/promises";
import { createServer } from "node:http";
import { extname, join, normalize } from "node:path";
import { fileURLToPath } from "node:url";

export const SITE_FOLDER = fileURLToPath(new URL("../../..", import.meta.url));

const TYPES = {
    ".html": "text/html; charset=utf-8",
    ".css": "text/css; charset=utf-8",
    ".js": "text/javascript; charset=utf-8",
    ".svg": "image/svg+xml",
    ".avif": "image/avif",
    ".webp": "image/webp",
    ".mp4": "video/mp4",
    ".woff2": "font/woff2",
};

/* GitHub Pages lets a browser keep each file for this time. */
const CACHE_RULE = "max-age=600";

const findFile = async (address) => {
    const { pathname } = new URL(address, "http://site");
    const file = join(SITE_FOLDER, normalize(decodeURIComponent(pathname)));
    const isFile = await stat(file).then((entry) => entry.isFile(), () => false);

    return isFile && file.startsWith(SITE_FOLDER) ? file : null;
};

const answerRequest = async (request, response) => {
    const file = await findFile(request.url);

    if (!file) {
        response.writeHead(404).end();

        return;
    }

    response.setHeader("Content-Type", TYPES[extname(file)] ?? "application/octet-stream");
    response.setHeader("Cache-Control", CACHE_RULE);
    createReadStream(file).pipe(response);
};

export const startServer = async () => {
    const server = createServer(answerRequest);

    await new Promise((resolve) => server.listen(0, "127.0.0.1", resolve));

    return {
        address: `http://127.0.0.1:${server.address().port}`,
        close: () => server.close(),
    };
};
