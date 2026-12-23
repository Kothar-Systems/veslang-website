"""The elements that give each token of a listing its color."""

import html


def escape_code(text):
    return html.escape(text, quote=False)


def make_span(css_class, text):
    """Text without a class gets no element."""
    if not css_class:
        return escape_code(text)

    return f'<span class="{css_class}">{escape_code(text)}</span>'
