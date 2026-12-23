"""The index of the search, which covers every page of the site."""

import json
import re

from builder.paths import WEB
from builder.page_rows import (
    SEARCH_WORDS,
    make_chapter_rows,
    make_error_rows,
    make_job_rows,
    make_page_rows,
)

INDEX = """\
/* Written by make.py. A row holds kind, page, title, link, text and other words for it. */
window.VES_INDEX = [
{rows}
];
"""


def check_search_words(rows):
    """Stops the build where search_words.json has a link that no row has."""
    links = {link for _, _, _, link, _, _ in rows}
    lost = [
        link for link in SEARCH_WORDS if re.sub(r"^guide/\.\./", "", f"guide/{link}") not in links
    ]

    if lost:
        raise SystemExit(f"data/search_words.json names no section: {lost}")


def write_search(groups, pages):
    """Takes the groups of the guide, and the title and body of each other page by its name."""
    chapters = [chapter for _, members in groups for chapter in members]
    rows = [row for chapter in chapters for row in make_chapter_rows(chapter)]

    for name, (title, body) in pages.items():
        rows += make_page_rows(name, title, body)

    check_search_words(rows)

    rows += make_job_rows() + make_error_rows()
    lines = ",\n".join(json.dumps(row, ensure_ascii=False) for row in rows)
    (WEB / "scripts" / "search_data.js").write_text(INDEX.format(rows=lines))
