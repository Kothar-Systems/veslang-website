"""The colors of code in C, C++, Rust and Ada."""

from builder.spans import make_span


def find_name_class(language, name, following):
    if language.normalize_name(name) in language.keywords:
        return "kw"

    if language.is_type(name):
        return "type"

    return "fn" if following == "(" else ""


def find_token_class(language, group, token, following):
    if group == "name":
        return find_name_class(language, token, following)

    return "" if group == "space" else group


def render_line(line, language):
    matches = list(language.pattern.finditer(line))
    tokens = [match.group() for match in matches]
    classes = [
        find_token_class(language, match.lastgroup, token, following)
        for match, token, following in zip(matches, tokens, [*tokens[1:], ""])
    ]

    return "".join(map(make_span, classes, tokens))
