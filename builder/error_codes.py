"""The error codes of the guide."""

import html

from builder.paths import ROOT
from builder.words import mark_code


def read_errors():
    out = {}

    for line in (ROOT / "guide" / "errors.txt").read_text().splitlines():
        if line.startswith("V"):
            code, text = line.split(" ", 1)
            out[code] = text

    return out


ERRORS = read_errors()


def make_error_tables():
    out = []

    for line in (ROOT / "guide" / "errors.txt").read_text().splitlines():
        if line.startswith("## "):
            if out:
                out.append("</dl>")

            out.append(f"<h2>{html.escape(line[3:])}</h2>\n<dl class=\"codes\">")
        else:
            code, text = line.split(" ", 1)
            text = mark_code(text[0].upper() + text[1:])
            out.append(f'<div id="{code}"><dt>{code}</dt><dd>{text}.</dd></div>')

    return "\n".join(out + ["</dl>"])
