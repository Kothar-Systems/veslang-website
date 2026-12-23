"""The colors of Ves code."""

import re

from builder.spans import make_span
from builder.ves_blocks import OpenBlocks, find_blocks_after
from builder.ves_tokens import split_tokens
from builder.ves_words import Line, Word, find_word_class

TOKEN_CLASSES = {"doc": "doc", "tag": "doc", "num": "num", "op": "op", "space": "", "bad": ""}
MARKS = {"?", "!", "$"}


def has_layout_words(line, is_in_layout):
    if re.search(r"\bat (byte|bit) \d", line):
        return True

    field = re.match(r"\s*\w+: .*\b(length|checksum|read|write)\b", line)

    return is_in_layout and field is not None


def split_words(line):
    """Pairs of the kind of a token and the token as a word of its line."""
    pairs = list(split_tokens(line.text))
    texts = ["", *(text for _, text in pairs), ""]
    first_place = next((place for place, (kind, _) in enumerate(pairs) if kind != "space"), None)

    return [
        (kind, Word(text, texts[place], texts[place + 2], place == first_place, line))
        for place, (kind, text) in enumerate(pairs)
    ]


def render_text(text):
    """A text with each value in braces set apart."""
    pieces = [piece for piece in re.split(r"(\{[^}]*\})", text) if piece]

    return "".join(make_span("hole" if piece[0] == "{" else "str", piece) for piece in pieces)


def render_token(kind, word):
    if kind == "text":
        return render_text(word.text)

    if kind == "name":
        return make_span(find_word_class(word), word.text)

    if word.text in MARKS:
        return make_span("mark", word.text)

    return make_span(TOKEN_CLASSES[kind], word.text)


def render_line(text, blocks, blocks_after):
    if blocks.doc:
        return make_span("doc", text)

    line = Line(
        text,
        has_claims=blocks.claims and blocks_after.claims,
        has_layout=has_layout_words(text, blocks.layout),
    )

    return "".join(render_token(kind, word) for kind, word in split_words(line))


def render_ves(lines):
    rendered = []
    blocks = OpenBlocks()

    for line in lines:
        blocks_after = find_blocks_after(line, blocks)
        rendered.append(render_line(line, blocks, blocks_after))
        blocks = blocks_after

    return rendered
