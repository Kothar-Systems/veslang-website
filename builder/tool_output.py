"""The words of a compiler or a program, as they came from it."""

import html


def choose_line_look(line):
    if line.startswith("error"):
        return "tl bad"

    return "tl way" if line.startswith(" ") else "tl"


def make_tool_lines(lines):
    """Puts each line in a span, with errors in red and without the lines that name a file."""
    spans = []

    for line in lines:
        if line.startswith("at src/"):
            continue

        text = html.escape(line, quote=False)
        spans.append(f'<span class="{choose_line_look(line)}">{text}</span>')

    return "<pre><code>" + "".join(spans) + "</code></pre>"
