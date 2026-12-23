"""The chapters of the guide, read from their Markdown."""

import re

import markdown

from builder.call_chapters import make_call_chapters
from builder.error_codes import make_error_tables
from builder.fences import put_figures, take_fences
from builder.library import make_directory
from builder.paths import ROOT
from builder.verdicts import count_verdicts
from builder.words import make_slug

OPENING = re.compile(r"# (.*)\n> (.*)\n")
SECTION_HEADING = re.compile(r"<h2>(.*?)</h2>")

INDEX_TABLE = re.compile(
    r"<table>(?=\s*<thead>\s*<tr>(?:(?!</tr>).)*<th>(?:Chapter|Example)</th>\s*</tr>)",
    re.S,
)


def fill_counts(text):
    text = text.replace("TODAY_BUILDS", str(count_verdicts("builds")))

    return text.replace("TODAY_STOPS", str(count_verdicts("stops")))


def dress_tables(body):
    """Lets wide tables scroll, and marks the tables that list chapters or examples."""
    body = body.replace("<table>", '<div class="scroll"><table>')
    body = body.replace("</table>", "</table></div>")

    return INDEX_TABLE.sub('<table class="index">', body)


def render_markdown(text):
    body = markdown.markdown(text, extensions=["tables", "sane_lists"])

    # A bar inside code needs a backslash in a Markdown table, and the backslash stays behind.
    body = re.sub(r"<code>[^<]*</code>", lambda code: code.group().replace("\\|", "|"), body)

    return dress_tables(body)


def list_sections(body):
    return [
        (make_slug(title), re.sub(r"<.*?>", "", title)) for title in SECTION_HEADING.findall(body)
    ]


def anchor_heading(heading):
    title = heading.group(1)
    anchor = make_slug(title)

    return f'<h2 id="{anchor}"><a href="#{anchor}">{title}</a></h2>'


def read_chapter(name):
    text = (ROOT / "guide" / f"{name}.md").read_text()
    opening = OPENING.match(text)
    title, about = opening.groups()

    text, figures = take_fences(fill_counts(text[opening.end():]))

    body = put_figures(render_markdown(text), figures)
    body = body.replace("<p>@@errors@@</p>", make_error_tables())
    body = body.replace("<p>@@library@@</p>", make_directory())

    return {
        "name": name,
        "title": title,
        "about": about,
        "body": SECTION_HEADING.sub(anchor_heading, body),
        "sections": list_sections(body),
    }


def read_contents():
    """contents.txt has the title of a group on one line and its chapters on the next."""
    lines = (ROOT / "guide" / "contents.txt").read_text().splitlines()
    groups = []

    for title, names in zip(lines[::2], lines[1::2]):
        groups.append((title, [read_chapter(name) for name in names.split()]))

        if title == "Standard library":
            groups.append(("Every call", make_call_chapters()))

    return groups
