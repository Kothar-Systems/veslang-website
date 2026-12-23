"""The index of the guide's search."""

import html
import json
import re

from builder.error_codes import ERRORS
from builder.paths import DATA, WEB, read_json

SEARCH_WORDS = read_json(DATA / "search_words.json")


def make_search_rows(chapter):
    """One row for each section: chapter, section, link, text and the words of other languages."""
    if "rows" in chapter:
        return chapter["rows"]

    parts = re.split(r'<h2 id="([^"]+)">.*?</h2>', chapter["body"])
    sections = [("", chapter["about"] + " " + parts[0]), *zip(parts[1::2], parts[2::2])]
    names = dict(chapter["parts"])
    rows = []

    for anchor, body in sections:
        link = chapter["name"] + ".html" + (f"#{anchor}" if anchor else "")
        plain = html.unescape(re.sub(r"<[^>]+>", " ", body))
        text = " ".join(plain.split())
        rows.append([chapter["title"], html.unescape(names.get(anchor, "")), link, text,
                     SEARCH_WORDS.get(link, "")])

    return rows


def write_search(groups):
    index = [row for _, chapters in groups for one in chapters for row in make_search_rows(one)]
    index += [
        ["Error codes", code, f"errors.html#{code}", text.replace("`", ""), ""]
        for code, text in ERRORS.items()
    ]
    lost = SEARCH_WORDS.keys() - {row[2] for row in index}

    if lost:
        raise SystemExit(f"data/search_words.json names no section: {sorted(lost)}")

    rows = ",\n".join(json.dumps(row, ensure_ascii=False) for row in index)
    (WEB / "search.js").write_text(f"window.VES_INDEX = [\n{rows}\n];\n")
