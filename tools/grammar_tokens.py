"""Splits Ves code into the tokens that the grammar page names."""

import re

TOKENS = re.compile(
    r'(?P<doc_tag>@\w+\s*"""[\s\S]*?""")'
    r'|(?P<text>"(?:\\.|[^"\\])*")'
    r"|(?P<quantity>\d[\d_]*(?:\.\d+)?(?:KiB|MiB|ms|us|uJ|s)\b)"
    r"|(?P<decimal>\d[\d_]*\.\d+(?:e-?\d+)?|\d[\d_]*e-?\d+)"
    r"|(?P<integer>0x[0-9A-Fa-f_]+|\d[\d_]*)"
    r"|(?P<TypeName>[A-Z]\w*)"
    r"|(?P<name>[a-z]\w*)"
    r"|(?P<NL>\n)"
    r"|(?P<sign>::|->|\.\.|[+*-][%|]|<<|>>|[=!<>]=|[-+*/%&|^<>=.,:;?!$~()\[\]{}_])"
    r"|(?P<space>[ \t]+)"
)

ASSEMBLY = re.compile(r"(?P<head>\basm touches [^\n{]*\{\n)(?P<lines>.*?)(?P<foot>\n *\})", re.S)
LINE_END = ("NL", "\n")


def read_tokens(source):
    """Pairs of a kind and its text, with each line of assembly as one token."""
    block = ASSEMBLY.search(source)

    if not block:
        return read_plain_tokens(source)

    tokens = read_plain_tokens(source[:block.start("lines")])

    for line in block["lines"].split("\n"):
        if line.strip():
            tokens += [("line", line.strip()), LINE_END]

    return tokens + read_plain_tokens(source[block.start("foot") + 1:])


def read_plain_tokens(source):
    """A line end inside round or square brackets, or after another line end, is no token."""
    tokens = []
    open_brackets = []

    for kind, text in match_tokens(source):
        is_inside = open_brackets and open_brackets[-1] in ("(", "[")
        is_repeated = tokens and tokens[-1][0] == "NL"

        if kind == "NL" and (is_inside or is_repeated):
            continue

        if text in ("(", "[", "{"):
            open_brackets.append(text)
        elif text in (")", "]", "}") and open_brackets:
            open_brackets.pop()

        tokens.append((kind, text))

    if tokens and tokens[-1][0] != "NL":
        tokens.append(LINE_END)

    return tokens


def closes_two_types(source, match):
    """A shift stands between spaces, and the end of a type inside another one does not."""
    return match.group() == ">>" and source[match.start() - 1] != " "


def match_tokens(source):
    place = 0

    while place < len(source):
        match = TOKENS.match(source, place)

        if not match:
            raise ValueError(f"no token at {source[place:place + 20]!r}")

        place = match.end()

        if closes_two_types(source, match):
            yield "sign", ">"
            yield "sign", ">"
        elif match.lastgroup != "space":
            yield match.lastgroup, match.group()
