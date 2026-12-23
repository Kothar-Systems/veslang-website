"""Small steps on text that many parts need."""

import html
import re


def mark_code(text):
    return re.sub(r"`([^`]+)`", r"<code>\1</code>", html.escape(text, quote=False))


def read_numbers(text):
    """Reads numbers and ranges, such as 1,4-6."""
    numbers = set()

    for item in (text or "").split(","):
        if "-" in item:
            first, last = item.split("-")
            numbers.update(range(int(first), int(last) + 1))
        elif item:
            numbers.add(int(item))

    return numbers


def read_options(text):
    return dict(word.split("=", 1) for word in text.split() if "=" in word)


def make_slug(text):
    text = html.unescape(re.sub(r"<.*?>", "", text))

    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")
