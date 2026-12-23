"""Listings of code with their title, marks and errors."""

import html
import re

from builder.error_codes import ERRORS
from builder.highlight import highlight, whole_switch
from builder.paths import ROOT, read_json
from builder.words import mark_code, read_numbers


def read_program(name, lines=None):
    path = ROOT / name if "/" in name else ROOT / "programs" / name
    text = path.read_text().rstrip("\n").split("\n")

    if lines:
        spans = [tuple(map(int, span.split("-"))) for span in lines.split(",")]

        return "\n\n".join("\n".join(text[first - 1:last]) for first, last in spans)

    return "\n".join(text)


SAID = {
    "c": "<b>It builds.</b> GCC 14.2 gives no warning, even with <code>-Wall</code> "
    "<code>-Wextra</code> "
    "<code>-Wconversion</code> <code>-Wstrict-overflow=5</code> and <code>-fanalyzer</code>.",
    "cpp": "<b>It builds.</b> G++ 14.2 gives no warning, even with <code>-Wall</code> "
    "<code>-Wextra</code> "
    "<code>-Wconversion</code> and <code>-Wstrict-overflow=5</code>.",
    "asm": "<b>It builds.</b> An assembler never looks at values.",
    "ves": "<b>It won't build.</b><pre><code>"
    '<span class="tl bad">error[V0501]: -limit may not fit in i32</span>'
    '<span class="tl">-limit is -2147483647..2147483648</span>'
    '<span class="tl">i32 holds -2147483648..2147483647</span></code></pre>',
}
TODAY = read_json(ROOT / "guide" / "today.json")


def make_listing(
    language,
    source,
    title="",
    mark="",
    stop="",
    up="",
    said="",
    level="",
    today=None,
):
    today = today or {}
    marked = read_numbers(mark)
    foot = ""
    kind = "code output" if language == "out" else "code"

    if stop:
        code, line = stop.split(":")
        marked.add(int(line))
        kind += " stopped"
        link = f'<a href="{up}guide/errors.html#{code}">{code}</a>'
        foot = (
            f'<p class="stop">The build stops on line {line} with {link}, '
            f"{mark_code(ERRORS[code])}.</p>"
        )

        if today.get("says"):
            words = make_tool_lines(today["says"]).replace(code, link, 1)
            here = " of this listing" if "needs" in today else ""
            foot = f'<div class="said"><b>The build stops on line {line}{here}.</b>{words}</div>'

    if said:
        foot = f'<div class="said">{SAID[said]}</div>'
        kind += " stopped" if said.endswith("ves") else ""

    if re.search(r"\bLinux::|\bStd(?:in|out)\b", source) and title == "src/main.ves":
        foot += (
            '<p class="yet">This is a program for your computer. Make its project with '
            "<code>ves new</code> and a name, and no board.</p>"
        )

    if level:
        foot += (
            f'<p class="yet">Write <code>proof = {level}</code> in <code>build.ves</code> '
            "for this one.</p>"
        )

    if "needs" in today and not title:
        names = [f"<code>{html.escape(one)}</code>" for one in today["needs"]]
        several = "s" if len(names) > 1 else ""
        joined = " and ".join(filter(None, [", ".join(names[:-1]), names[-1]]))
        foot += f'<p class="yet">This goes on from the listing{several} of {joined} above.</p>'

    if today.get("verdict") == "not yet":
        foot += '<p class="yet">Version 6 doesn\'t build this one yet.</p>'

    head = f"<figcaption>{html.escape(title)}</figcaption>" if title else ""
    body = highlight(source, language, marked)

    foot = whole_switch(body) + foot

    return (
        f'<figure class="{kind}">{head}<pre tabindex="0"><code>{body}</code></pre>{foot}</figure>'
    )


def make_tool_lines(lines):
    """A tool's own words, one line each, with the error in red."""
    out = []

    for line in lines:
        if line.startswith("at src/"):
            continue

        kind = "tl bad" if line.startswith("error") else "tl"
        out.append(f'<span class="{kind}">{html.escape(line, quote=False)}</span>')

    return "<pre><code>" + "".join(out) + "</code></pre>"
