"""Listings of code with their title, their marks and what the build says."""

import html
import re

from builder.error_codes import ERRORS
from builder.highlight import highlight, make_fold_switch
from builder.tool_output import make_tool_lines
from builder.words import mark_code, read_numbers

BUILD_NOTES = {
    "c": "<b>It builds.</b> GCC 14.2 gives no warning, even with <code>-Wall</code> "
    "<code>-Wextra</code> <code>-Wconversion</code> <code>-Wstrict-overflow=5</code> and "
    "<code>-fanalyzer</code>.",
    "cpp": "<b>It builds.</b> G++ 14.2 gives no warning, even with <code>-Wall</code> "
    "<code>-Wextra</code> <code>-Wconversion</code> and <code>-Wstrict-overflow=5</code>.",
    "asm": "<b>It builds.</b> An assembler never looks at values.",
    "ves": "<b>It won't build.</b><pre><code>"
    '<span class="tl bad">error[V0501]: -limit may not fit in i32</span>'
    '<span class="tl">-limit is -2147483647..2147483648</span>'
    '<span class="tl">i32 holds -2147483648..2147483647</span></code></pre>',
}


def name_look(language, options):
    look = "code output" if language == "out" else "code"
    is_refused = "stop" in options or options.get("said") == "ves"

    return f"{look} stopped" if is_refused else look


def list_marked_lines(options):
    numbers = read_numbers(options.get("mark"))

    if "stop" in options:
        numbers.add(int(options["stop"].split(":")[1]))

    return numbers


def make_stop_note(stop, verdict, path_to_root):
    """`stop` holds an error code and a line, such as V0501:3."""
    code, line = stop.split(":")
    link = f'<a href="{path_to_root}guide/errors.html#{code}">{code}</a>'

    if not verdict.get("says"):
        return (
            f'<p class="stop">The build stops on line {line} with {link}, '
            f"{mark_code(ERRORS[code])}.</p>"
        )

    place = f"line {line} of this listing" if "needs" in verdict else f"line {line}"
    error = make_tool_lines(verdict["says"]).replace(code, link, 1)

    return f'<div class="said"><b>The build stops on {place}.</b>{error}</div>'


def make_build_note(options, verdict, path_to_root):
    if "said" in options:
        return f'<div class="said">{BUILD_NOTES[options["said"]]}</div>'

    if "stop" in options:
        return make_stop_note(options["stop"], verdict, path_to_root)

    return ""


def make_computer_note(source, title):
    uses_computer = re.search(r"\bLinux::|\bStd(?:in|out)\b", source)

    if not uses_computer or title != "src/main.ves":
        return ""

    return (
        '<p class="yet">This is a program for your computer. Make its project with '
        "<code>ves new</code> and a name, and no board.</p>"
    )


def make_proof_note(level):
    if not level:
        return ""

    return (
        f'<p class="yet">Write <code>proof = {level}</code> in <code>build.ves</code> '
        "for this one.</p>"
    )


def make_needs_note(names):
    if not names:
        return ""

    codes = [f"<code>{html.escape(name)}</code>" for name in names]
    plural = "s" if len(codes) > 1 else ""
    joined = " and ".join(filter(None, [", ".join(codes[:-1]), codes[-1]]))

    return f'<p class="yet">This goes on from the listing{plural} of {joined} above.</p>'


def make_version_note(verdict):
    if verdict.get("verdict") != "not yet":
        return ""

    return '<p class="yet">Version 6 doesn\'t build this one yet.</p>'


def make_listing(language, source, options, verdict, path_to_root=""):
    """`options` may hold title, mark, stop, said and level."""
    title = options.get("title", "")
    caption = f"<figcaption>{html.escape(title)}</figcaption>" if title else ""
    body = highlight(source, language, list_marked_lines(options))

    notes = "".join([
        make_fold_switch(body),
        make_build_note(options, verdict, path_to_root),
        make_computer_note(source, title),
        make_proof_note(options.get("level")),
        make_needs_note([] if title else verdict.get("needs", [])),
        make_version_note(verdict),
    ])

    return (
        f'<figure class="{name_look(language, options)}">{caption}'
        f'<pre tabindex="0"><code>{body}</code></pre>{notes}</figure>'
    )
