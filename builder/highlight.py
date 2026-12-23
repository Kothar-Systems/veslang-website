"""Turns code into HTML with one element for each line."""

from builder import assembly, foreign_code, foreign_languages
from builder.grammar_text import render_rule_line
from builder.spans import escape_code
from builder.terminal_text import render_command, render_output
from builder.ves_code import render_ves
from builder.ves_tokens import KEYWORDS, tokens

# The scripts in tools/ import KEYWORDS and tokens from here.
__all__ = ["KEYWORDS", "highlight", "tokens", "whole_switch"]

FOREIGN_LANGUAGES = {
    "c": foreign_languages.C,
    "cpp": foreign_languages.CPP,
    "rust": foreign_languages.RUST,
    "ada": foreign_languages.ADA,
}

LINE_RENDERERS = {
    "asm": assembly.render_line,
    "sh": render_command,
    "out": render_output,
    "grammar": render_rule_line,
}

MOST_OPEN_LINES = 28


def render_code(lines, language):
    if language == "ves":
        return render_ves(lines)

    if language in FOREIGN_LANGUAGES:
        return [foreign_code.render_line(line, FOREIGN_LANGUAGES[language]) for line in lines]

    return [LINE_RENDERERS.get(language, escape_code)(line) for line in lines]


def make_line(line, code, is_marked):
    hit = " hit" if is_marked else ""
    carets = " carets" if set(line.strip()) == {"^"} else ""
    inset = len(line) - len(line.lstrip(" "))
    style = f' style="--in: {inset}"' if inset else ""

    return f'<span class="ln{hit}{carets}"{style}>{code}\n</span>'


def highlight(source, language, marked=()):
    """Lines in `marked` get the class hit. They count from 1."""
    lines = source.rstrip("\n").split("\n")
    rendered = render_code(lines, language)

    return "".join(
        make_line(line, code, number in marked)
        for number, (line, code) in enumerate(zip(lines, rendered), 1)
    )


def whole_switch(body):
    """A listing with a marked line stays open, since the fold would hide the line it is about."""
    line_count = body.count('<span class="ln')

    if line_count <= MOST_OPEN_LINES or '<span class="ln hit' in body:
        return ""

    return (
        '<label class="whole"><input type="checkbox">'
        f'<span class="more-lines">Show all {line_count} lines</span>'
        '<span class="fewer-lines">Show fewer lines</span></label>'
    )
