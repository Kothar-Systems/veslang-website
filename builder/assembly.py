"""The colors of assembly."""

import re

from builder.spans import escape_code, make_span

LINE = re.compile(r"(\s*)(\.?\w+)(:?)(.*)$")
OPERAND = re.compile(r"\b(?P<type>r\d+|lr|sp|pc)\b|(?P<num>#\d+)")


def find_head_class(word, colon):
    if colon:
        return "fn"

    return "doc" if word.startswith(".") else "kw"


def render_operand(match):
    return make_span(match.lastgroup, match.group())


def render_line(line):
    match = LINE.match(line)

    if not match:
        return escape_code(line)

    indent, word, colon, operands = match.groups()
    head = make_span(find_head_class(word, colon), word)

    return indent + head + colon + OPERAND.sub(render_operand, escape_code(operands))
