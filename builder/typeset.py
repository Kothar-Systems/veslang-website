"""Sets curly quotes and keeps a number and its unit on one line, outside of code."""

import re

TAG = re.compile(r"(<[^>]+>)")
CODE = {"pre", "code", "script", "style", "svg"}
UNITS = r"%|ns|µs|ms|s|min|bytes|KB|MB|GB|Hz|MHz|km|rpm|cycles|instr\."
MEASURE = re.compile(rf"(\d) (?=(?:{UNITS})(?![\w-]))")


def curl(text, before):
    """Turns straight quotes into curly ones. `before` is the letter in front of the text."""
    text = text.replace("&#x27;", "'").replace("&quot;", '"')
    out = []

    for letter in text:
        opens = before in ("", "(", "[") or before.isspace()

        if letter == "'":
            letter = "‘" if opens else "’"
        elif letter == '"':
            letter = "“" if opens else "”"

        out.append(letter)
        before = letter

    return "".join(out)


def typeset(page):
    out = []
    inside = []
    before = ""

    for part in TAG.split(page):
        if part.startswith("<"):
            name = re.match(r"</?\s*([a-zA-Z0-9]*)", part).group(1).lower()

            if name in CODE and part.startswith("</"):
                inside.pop()
                before = "x"
            elif name in CODE and not part.endswith("/>"):
                inside.append(name)
            elif name in ("p", "li", "td", "th", "div", "dd", "dt", "h1", "h2", "h3"):
                before = ""
        elif part and not inside:
            part = MEASURE.sub("\\1\u00a0", curl(part, before))
            before = part[-1]

        out.append(part)

    return "".join(out)
