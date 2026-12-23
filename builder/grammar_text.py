"""The colors of the grammar rules."""

import html
import re

from builder.spans import make_span


def render_piece(piece):
    if piece.startswith(('"', "'")):
        return make_span("str", piece)

    return re.sub(r"[\[\]{}()|=]", r'<span class="op">\g<0></span>', html.escape(piece))


def render_rule_line(line):
    head = re.match(r"\w+(?= = )", line)
    name = head.group() if head else ""
    pieces = re.split(r"(\"[^\"]*\"|'[^']*')", line.removeprefix(name))

    return make_span("fn" if name else "", name) + "".join(map(render_piece, pieces))
