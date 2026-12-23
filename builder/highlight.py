"""Turns Ves, C, shell and compiler output into HTML with one class for each kind of token."""

import html
import re

KEYWORDS = set(
    "type choice record layout journal states reactor interrupt connect module use extern reserve "
    "check var ghost owns input output on every when wait for in collect "
    "ret none never true false and or not as if change take copy ref untrusted secret atomic dma "
    "asm quote of per".split()
)
BUILT_IN = set(
    "u8 u16 u32 u64 i8 i16 i32 i64 usize isize bool text addr f32 f64 fraction16 fraction32 "
    "fixed32 vector3 fresh name code".split()
)
LAYOUT_WORDS = set(
    "at byte bit width read write acknowledge consume after big little length checksum".split()
)
CLAIMS = set(
    "public vectorized kernel unroll tile decreases cycles stack bytes energy naked region phase "
    "consteval align linear release zeroed little big priority gap overrun deadline output input "
    "analog interrupt pins".split()
)
CLAIM_VALUES = set("drop latest fault rising falling both before_dram".split())
TOKEN = re.compile(
    r'(?P<doc>""")'
    r'|(?P<text>"[^"\n]*")'
    r"|(?P<tag>@[a-z]+)"
    r"|(?P<num>0x[0-9A-Fa-f_]+|\d[\d_]*(?:\.\d+)?(?:KiB|MiB|uJ|ms|us|s)?\b)"
    r"|(?P<name>\^?[A-Za-z_][A-Za-z0-9_]*)"
    r"|(?P<op>->|::|\.\.|\+%|-%|\*%|\+\||-\||\*\||<<|>>|==|!=|<=|>=|[-+*/%&|^=<>.,:;?!$~(){}\[\]])"
    r"|(?P<space>\s+)"
    r"|(?P<bad>.)"
)


def span(kind, text):
    return f'<span class="{kind}">{html.escape(text, quote=False)}</span>'


def text_token(token):
    out = []

    for part in re.split(r"(\{[^}]*\})", token):
        out.append(span("hole" if part.startswith("{") else "str", part) if part else "")

    return "".join(out)


def tokens(line):
    for match in TOKEN.finditer(line):
        yield match.lastgroup, match.group()


def ves_line(line, state):
    if state["doc"]:
        if line.strip() == '"""':
            state["doc"] = False

        return span("doc", line)

    out = []
    parts = list(tokens(line))
    layout = bool(re.search(r"\bat (byte|bit) \d", line)) or bool(
        re.match(r"\s*\w+: .*\b(length|checksum|read|write)\b", line) and state["layout"]
    )
    claims_here = state["claims"] > 0

    if re.search(r"\$ \{", line):
        state["claims"] = 1
    elif claims_here and line.strip().startswith("}"):
        state["claims"] = 0
        claims_here = False

    if re.search(r"(:|=) layout \{", line):
        state["layout"] = True
    elif line.startswith("}"):
        state["layout"] = False

    for place, (kind, token) in enumerate(parts):
        after = parts[place + 1][1] if place + 1 < len(parts) else ""
        before = parts[place - 1][1] if place else ""
        first = not any(other_kind != "space" for other_kind, _ in parts[:place])

        if kind == "space":
            out.append(token)
        elif kind == "doc":
            state["doc"] = not state["doc"]
            out.append(span("doc", token))
        elif kind == "tag":
            out.append(span("doc", token))
        elif kind == "text":
            out.append(text_token(token))
        elif kind == "num":
            out.append(span("num", token))
        elif kind == "op":
            mark = token in "?!$" and len(token) == 1
            out.append(span("mark" if mark else "op", token))
        elif kind == "bad":
            out.append(html.escape(token, quote=False))
        elif claims_here and first and token in CLAIMS:
            out.append(span("claim", token))
        elif claims_here and token in CLAIM_VALUES:
            out.append(span("claim", token))
        elif layout and token in LAYOUT_WORDS and not first:
            out.append(span("lay", token))
        elif re.search(r"\bat 0x", line) and token == "at":
            out.append(span("kw", token))
        elif token in ("frame", "unit"):
            named = first and after == " " and parts[place + 2][0] == "name"
            out.append(span("kw", token) if named else token)
        elif token == "within":
            out.append(span("kw", token) if "wait " in line else token)
        elif token == "reduce":
            kind = "fn" if after == "(" else "kw"
            out.append(span(kind, token))
        elif token in ("name", "code") and not re.search(r"\(.*: name\b.*= code \{", line):
            out.append(token)
        elif token in KEYWORDS and before != "." and after not in ("(", "::"):
            out.append(span("kw", token))
        elif token in ("on", "when", "for") and before != ".":
            out.append(span("kw", token))
        elif re.match(r"\s*on (start|dma)", line) and token in ("start", "half", "full"):
            out.append(span("kw", token))
        elif re.search(r"\bjournal in\b|\bmigrate from\b", line) and token in (
            "version", "migrate", "from",
        ):
            out.append(span("kw", token))
        elif token == "touches" or (token == "c" and "extern" in line):
            out.append(span("kw", token))
        elif token == "cycles":
            out.append(span("kw", token))
        elif token.lstrip("^") in BUILT_IN or token.lstrip("^")[0].isupper():
            out.append(span("type", token))
        elif after == "(":
            out.append(span("fn", token))
        else:
            out.append(html.escape(token, quote=False))

    return "".join(out)


WORDS = {
    "today": "use when while break continue give once agent on every check all any and or not true "
    "false code asm task thread wait big little unsigned signed as",
    "c": "static const volatile unsigned int char void return if else while for struct switch case "
    "break default enum typedef long extern sizeof do",
    "cpp": "static const constexpr volatile unsigned int char bool void return if else while for "
    "struct class switch case break default enum typedef long extern sizeof template typename "
    "auto public private explicit operator static_cast reinterpret_cast static_assert true false "
    "this using namespace",
    "rust": "fn let mut const pub extern for in if else while loop match return break impl struct "
    "enum use self Self as true false unsafe static type where move ref",
    "ada": "package body is begin end procedure function return type array range of constant for "
    "loop in reverse while if then elsif else exit when and or xor not mod with use pragma others "
    "out new subtype",
}
WORDS = {name: set(text.split()) for name, text in WORDS.items()}
NOTES = {
    "today": r"(?!)",
    "c": r"//.*|/\*.*?\*/",
    "cpp": r"//.*|/\*.*?\*/",
    "rust": r"//.*",
    "ada": r"--.*",
}
RUST_TYPES = re.compile(r"(?:[iu](?:8|16|32|64|size)|bool|str)$")


def token_pattern(language):
    number = (
        r"\b\d[\d_]*(?:#[0-9A-Fa-f_]+#)?\b"
        if language == "ada"
        else r"\b0x[0-9A-Fa-f_]+u?\b|\b\d[\d_]*(?:[iu]\d+)?\b"
    )
    before = r"#!?\[[^\]]*\]" if language == "rust" else r"^\s*#\w+"

    return re.compile(
        rf"(?P<note>{NOTES[language]})|(?P<pre>{before})"
        r"|(?P<text>\"[^\"\n]*\"|<[a-z0-9_/]+(?:\.h)?>(?=\s*$)|'[^'\\]'(?!\w))"
        rf"|(?P<num>{number})|(?P<name>[A-Za-z_]\w*!?)|(?P<space>\s+)|(?P<op>.)"
    )


PATTERNS = {name: token_pattern(name) for name in WORDS}


def is_type(language, token):
    if language == "today":
        return bool(re.match(r"(u?int\d+|float\d+|address|bool|none|bits|reg)$", token))

    if language == "rust":
        return bool(RUST_TYPES.match(token)) or token[0].isupper()

    if language == "ada":
        return token.startswith("Unsigned_") or token in ("Integer", "String", "Boolean")

    return token.endswith("_t") or bool(
        re.match(r"[A-Z][A-Za-z0-9]*[a-z0-9]$|[A-Z]{2,}\w*$", token)
    )


def code_line(language):
    def render(line, _state):
        out = []
        parts = [(match.lastgroup, match.group()) for match in PATTERNS[language].finditer(line)]

        for place, (kind, token) in enumerate(parts):
            after = parts[place + 1][1] if place + 1 < len(parts) else ""
            word = token.lower() if language == "ada" else token

            if kind == "note":
                out.append(span("doc", token))
            elif kind == "pre":
                out.append(span("mark" if language == "rust" else "kw", token))
            elif kind == "name" and word in WORDS[language]:
                out.append(span("kw", token))
            elif kind == "text":
                out.append(span("str", token))
            elif kind == "num":
                out.append(span("num", token))
            elif kind == "name" and is_type(language, token):
                out.append(span("type", token))
            elif kind == "name" and after == "(":
                out.append(span("fn", token))
            elif kind == "op":
                out.append(span("op", token))
            else:
                out.append(html.escape(token, quote=False))

        return "".join(out)

    return render


def asm_line(line, _state):
    match = re.match(r"(\s*)(\.?\w+)(:?)(.*)$", line)

    if not match:
        return html.escape(line, quote=False)

    space, word, colon, rest = match.groups()
    kind = "fn" if colon else "doc" if word.startswith(".") else "kw"
    rest = re.sub(r"\b(r\d+|lr|sp|pc)\b|(#\d+)", lambda found: span(
        "type" if found.group(1) else "num", found.group()), html.escape(rest, quote=False))

    return space + span(kind, word) + colon + rest


def shell_line(line, _state):
    words = line.split(" ")

    if words[0] == "ves" and len(words) > 1:
        rest = [span("num" if word.startswith("--") else "arg", word) for word in words[2:]]

        return " ".join([span("fn", "ves"), span("kw", words[1])] + rest)

    return html.escape(line, quote=False)


def output_line(line, _state):
    match = re.match(r"(error|warning)(\[V\d+\])(:.*)?$", line)

    if match:
        kind = "err" if match.group(1) == "error" else "warn"
        text = html.escape(match.group(3) or "", quote=False)

        return span(kind, match.group(1) + match.group(2)) + text

    if re.match(r"\s*\^+\s*$", line):
        return span("err", line)

    if line.startswith("help:"):
        return span("help", "help:") + html.escape(line[5:], quote=False)

    return html.escape(line, quote=False)


def grammar_line(line, _state):
    out = []

    for part in re.split(r"(\"[^\"]*\"|'[^']*')", line):
        if part[:1] in ('"', "'"):
            out.append(span("str", part))
            continue

        head = re.match(r"(\w+)( = .*)", part) if not out else None

        if head:
            out.append(span("fn", head.group(1)))
            part = head.group(2)

        out.append(re.sub(r"([\[\]{}()|=])", r'<span class="op">\1</span>', html.escape(part)))

    return "".join(out)


LINES = {
    "ves": ves_line,
    "today": code_line("today"),
    "c": code_line("c"),
    "cpp": code_line("cpp"),
    "rust": code_line("rust"),
    "ada": code_line("ada"),
    "asm": asm_line,
    "sh": shell_line,
    "out": output_line,
    "grammar": grammar_line,
}


def highlight(source, language, marked=()):
    """Gives one <span class="ln"> for each line. Lines in `marked` also get the class hit."""
    state = {"doc": False, "claims": 0, "layout": False}
    render = LINES.get(language, lambda line, _state: html.escape(line, quote=False))
    out = []

    for number, line in enumerate(source.rstrip("\n").split("\n"), 1):
        hit = " hit" if number in marked else ""
        inset = len(line) - len(line.lstrip(" "))
        style = f' style="--in: {inset}"' if inset else ""
        carets = " carets" if set(line.strip()) == {"^"} else ""
        out.append(f'<span class="ln{hit}{carets}"{style}>{render(line, state)}\n</span>')

    return "".join(out)


def whole_switch(body):
    """The switch under a listing that would fill a screen, which opens all of its lines.

    A listing with a marked line stays open, since the fold would hide the line it is about.
    """
    lines = body.count('<span class="ln')

    if lines <= 28 or '<span class="ln hit' in body:
        return ""

    return (
        '<label class="whole"><input type="checkbox">'
        f'<span class="more-lines">Show all {lines} lines</span>'
        '<span class="fewer-lines">Show fewer lines</span></label>'
    )
