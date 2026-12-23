"""The index of the search, which covers every page of the site."""

import html
import json
import re

from builder.error_codes import ERRORS
from builder.paths import DATA, WEB, read_json
from builder.results import JOBS

SEARCH_WORDS = read_json(DATA / "search_words.json")
LONGEST_TEXT = 4000


def strip_marks(body):
    body = re.sub(r"<(script|svg|canvas|video)\b.*?</\1>", " ", body, flags=re.S)
    plain = html.unescape(re.sub(r"<[^>]+>", " ", body))

    return " ".join(plain.split())


def make_chapter_rows(chapter):
    """One row for each section: kind, page, title, link, text and the words of other languages."""
    if "rows" in chapter:
        return chapter["rows"]

    parts = re.split(r'<h2 id="([^"]+)">.*?</h2>', chapter["body"])
    sections = [("", chapter["about"] + " " + parts[0]), *zip(parts[1::2], parts[2::2])]
    names = dict(chapter["parts"])
    rows = []

    for anchor, body in sections:
        link = chapter["name"] + ".html" + (f"#{anchor}" if anchor else "")
        title = html.unescape(names.get(anchor, "")) or chapter["title"]
        rows.append([
            "section" if anchor else "page", chapter["title"] if anchor else "Guide", title,
            f"guide/{link}", strip_marks(body), SEARCH_WORDS.get(link, ""),
        ])

    return rows


def make_page_rows(name, title, body):
    """One row for each heading of a page outside the guide."""
    parts = re.split(r"<h2([^>]*)>(.*?)</h2>", body, flags=re.S)
    link = f"{name}.html"
    words = SEARCH_WORDS.get(f"../{link}", "")
    rows = [["page", "Ves", title, link, strip_marks(parts[0])[:LONGEST_TEXT], words]]

    for place in range(1, len(parts), 3):
        own = re.search(r'id="([^"]+)"', parts[place])
        around = re.findall(r'<(?:section|details)\b[^>]*\bid="([^"]+)"', parts[place - 1])
        anchor = own.group(1) if own else around[-1] if around else ""
        link = f"{name}.html" + (f"#{anchor}" if anchor else "")
        text = strip_marks(parts[place + 2])[:LONGEST_TEXT]
        words = SEARCH_WORDS.get(f"../{link}", "")
        rows.append(["section", title, strip_marks(parts[place + 1]), link, text, words])

    return rows


def write_search(groups, pages):
    """Writes the index from the chapters of the guide and the title and body of each page."""
    index = [row for _, chapters in groups for one in chapters for row in make_chapter_rows(one)]

    for name, (title, body) in pages.items():
        index += make_page_rows(name, title, body)

    links = {row[3] for row in index}
    lost = [
        link for link in SEARCH_WORDS if re.sub(r"^guide/\.\./", "", f"guide/{link}") not in links
    ]

    if lost:
        raise SystemExit(f"data/search_words.json names no section: {lost}")

    index += [
        ["section", "Benchmarks", title, f"results/{job}.html", about, ""]
        for job, (title, about) in JOBS.items()
    ]
    index += [
        ["error", "Error codes", code, f"guide/errors.html#{code}", text.replace("`", ""), ""]
        for code, text in ERRORS.items()
    ]
    rows = ",\n".join(json.dumps(row, ensure_ascii=False) for row in index)
    (WEB / "scripts" / "search_data.js").write_text(
        "/* Written by make.py. A row holds kind, page, title, link, text and other words for it. */\n"
        f"window.VES_INDEX = [\n{rows}\n];\n"
    )
