"""The words of a compiler or a program, as they came from it."""

import html


def make_tool_lines(lines):
    """Puts each line in a span, with errors in red and without the lines that name a file."""
    spans = []

    for line in lines:
        if line.startswith("at src/"):
            continue

        kind = "tl bad" if line.startswith("error") else "tl"
        spans.append(f'<span class="{kind}">{html.escape(line, quote=False)}</span>')

    return "<pre><code>" + "".join(spans) + "</code></pre>"
