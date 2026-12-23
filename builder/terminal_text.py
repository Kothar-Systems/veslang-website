"""The colors of terminal text."""

import re

from builder.spans import escape_code, make_span

MESSAGE_CLASSES = {"error": "err", "warning": "warn"}
HELP = "help:"


def render_argument(word):
    return make_span("num" if word.startswith("--") else "arg", word)


def render_command(line):
    program, *words = line.split(" ")

    if program != "ves" or not words:
        return escape_code(line)

    command, *arguments = words
    spans = [make_span("fn", program), make_span("kw", command)]

    return " ".join([*spans, *map(render_argument, arguments)])


def render_output(line):
    message = re.match(r"(error|warning)(\[V\d+\])(:.*)?$", line)

    if message:
        kind, code, text = message.groups(default="")

        return make_span(MESSAGE_CLASSES[kind], kind + code) + escape_code(text)

    if re.match(r"\s*\^+\s*$", line):
        return make_span("err", line)

    if line.startswith(HELP):
        return make_span("help", HELP) + escape_code(line.removeprefix(HELP))

    return escape_code(line)
