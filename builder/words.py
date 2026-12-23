"""Small steps on text that many parts need."""

import html
import re


def mark_code(text):
    return re.sub(r"`([^`]+)`", r"<code>\1</code>", html.escape(text, quote=False))


def read_numbers(text):
    out = set()

    for part in (text or "").split(","):
        if "-" in part:
            first, last = part.split("-")
            out.update(range(int(first), int(last) + 1))
        elif part:
            out.add(int(part))

    return out


def read_options(text):
    return dict(part.split("=", 1) for part in text.split() if "=" in part)


def make_slug(text):
    text = re.sub(r"<.*?>", "", text)

    return re.sub(r"[^a-z0-9]+", "-", html.unescape(text).lower()).strip("-")
