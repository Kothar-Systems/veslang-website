"""Curly quotes, and numbers that stay on one line with their unit, outside of code."""

import re

TAG = re.compile(r"(<[^>]+>)")
CODE = {"pre", "code", "script", "style", "svg"}
BLOCKS = {"p", "li", "td", "th", "div", "dd", "dt", "h1", "h2", "h3"}
UNITS = r"%|ns|µs|ms|s|min|bytes|KB|MB|GB|Hz|MHz|km|rpm|cycles|instr\."
MEASURE = re.compile(rf"(\d) (?=(?:{UNITS})(?![\w-]))")
CURLY_QUOTES = {"'": ("‘", "’"), '"': ("“", "”")}
NO_BREAK_SPACE = "\u00a0"


def is_quote_open(letter_before):
    return letter_before in ("", "(", "[") or letter_before.isspace()


def curl_quotes(text, letter_before):
    text = text.replace("&#x27;", "'").replace("&quot;", '"')
    letters = []

    for letter in text:
        if letter in CURLY_QUOTES:
            opening, closing = CURLY_QUOTES[letter]
            letter = opening if is_quote_open(letter_before) else closing

        letters.append(letter)
        letter_before = letter

    return "".join(letters)


def join_measures(text):
    return MEASURE.sub(rf"\1{NO_BREAK_SPACE}", text)


def read_tag_name(tag):
    return re.match(r"</?\s*([a-zA-Z0-9]*)", tag).group(1).lower()


def update_open_code(open_code, tag):
    name = read_tag_name(tag)

    if name not in CODE:
        return

    if tag.startswith("</"):
        open_code.pop()
    elif not tag.endswith("/>"):
        open_code.append(name)


def find_letter_before(tag, letter_before):
    """The letter that decides the way of a quote right behind the tag."""
    name = read_tag_name(tag)

    if name in BLOCKS:
        return ""

    if name in CODE and tag.startswith("</"):
        return "x"

    return letter_before


def typeset(page):
    pieces = []
    open_code = []
    letter_before = ""

    for piece in TAG.split(page):
        if piece.startswith("<"):
            update_open_code(open_code, piece)
            letter_before = find_letter_before(piece, letter_before)
        elif piece and not open_code:
            piece = join_measures(curl_quotes(piece, letter_before))
            letter_before = piece[-1]

        pieces.append(piece)

    return "".join(pieces)
