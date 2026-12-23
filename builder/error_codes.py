"""The error codes of the guide."""

import html

from builder.paths import ROOT
from builder.words import mark_code

LINES = (ROOT / "guide" / "errors.txt").read_text().splitlines()
ERRORS = dict(line.split(" ", 1) for line in LINES if not line.startswith("## "))


def make_error_entry(code, meaning):
    sentence = mark_code(meaning[0].upper() + meaning[1:])

    return f'<div id="{code}"><dt>{code}</dt><dd>{sentence}.</dd></div>'


def make_error_tables():
    """One list under each heading of errors.txt."""
    rows = []

    for line in LINES:
        if line.startswith("## "):
            if rows:
                rows.append("</dl>")

            rows.append(f'<h2>{html.escape(line[3:])}</h2>\n<dl class="codes">')
        else:
            rows.append(make_error_entry(*line.split(" ", 1)))

    return "\n".join([*rows, "</dl>"])
