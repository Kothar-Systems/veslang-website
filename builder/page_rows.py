"""The rows of the search for every page of the site."""

import html
import re

from builder.benchmark_jobs import JOBS
from builder.error_codes import ERRORS
from builder.paths import DATA, read_json
from builder.search_row import make_search_row

# Links from guide/ with the words that readers of other languages may type.
SEARCH_WORDS = read_json(DATA / "search_words.json")
LONGEST_TEXT = 4000


def strip_tags(body):
    body = re.sub(r"<(script|svg|canvas|video)\b.*?</\1>", " ", body, flags=re.S)
    text = html.unescape(re.sub(r"<[^>]+>", " ", body))

    return " ".join(text.split())


def cut_plain_text(body):
    return strip_tags(body)[:LONGEST_TEXT]


def make_chapter_rows(chapter):
    """One row for the opening of a chapter and one for each of its sections."""
    if "search_rows" in chapter:
        return chapter["search_rows"]

    pieces = re.split(r'<h2 id="([^"]+)">.*?</h2>', chapter["body"])
    opening = strip_tags(f"{chapter['about']} {pieces[0]}")
    section_titles = dict(chapter["sections"])

    page = f"{chapter['name']}.html"
    words = SEARCH_WORDS.get(page, "")
    rows = [make_search_row("page", "Guide", chapter["title"], f"guide/{page}", opening, words)]

    for anchor, body in zip(pieces[1::2], pieces[2::2]):
        address = f"{page}#{anchor}"
        rows.append(
            make_search_row(
                "section",
                chapter["title"],
                html.unescape(section_titles[anchor]),
                f"guide/{address}",
                strip_tags(body),
                SEARCH_WORDS.get(address, ""),
            )
        )

    return rows


def find_anchor(attributes, body_before):
    """The anchor of a heading, or of the last section or fold that opens before it."""
    own_anchor = re.search(r'id="([^"]+)"', attributes)

    if own_anchor:
        return own_anchor.group(1)

    outer_anchors = re.findall(r'<(?:section|details)\b[^>]*\bid="([^"]+)"', body_before)

    return outer_anchors[-1] if outer_anchors else ""


def make_page_rows(name, title, body):
    """One row for the opening of a page outside the guide and one for each of its headings."""
    pieces = re.split(r"<h2([^>]*)>(.*?)</h2>", body, flags=re.S)
    page = f"{name}.html"
    words = SEARCH_WORDS.get(f"../{page}", "")
    rows = [make_search_row("page", "Ves", title, page, cut_plain_text(pieces[0]), words)]

    sections = zip(pieces[::3], pieces[1::3], pieces[2::3], pieces[3::3])

    for body_before, attributes, heading, section_body in sections:
        anchor = find_anchor(attributes, body_before)
        link = f"{page}#{anchor}" if anchor else page
        words = SEARCH_WORDS.get(f"../{link}", "")
        text = cut_plain_text(section_body)
        rows.append(make_search_row("section", title, strip_tags(heading), link, text, words))

    return rows


def make_job_rows():
    return [
        make_search_row("section", "Benchmarks", title, f"results/{job}.html", about)
        for job, (title, about) in JOBS.items()
    ]


def make_error_rows():
    return [
        make_search_row(
            "error",
            "Error codes",
            code,
            f"guide/errors.html#{code}",
            meaning.replace("`", ""),
        )
        for code, meaning in ERRORS.items()
    ]
