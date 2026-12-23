#!/usr/bin/env python3
"""Writes the site from pages/, guide/ and programs/."""

import hashlib
import html
import json
import pathlib
import re
import sys

import markdown

ROOT = pathlib.Path(__file__).resolve().parent
WEB = ROOT / "web"
DATA = ROOT / "data"
sys.path.insert(0, str(ROOT / "tools"))

import benchmarks  # noqa: E402
from highlight import highlight, whole_switch  # noqa: E402
from typeset import typeset  # noqa: E402
import targets  # noqa: E402

PAGES = [
    ("index", "", "Ves, the language for embedded systems"),
    ("why", "Why Ves", "Why Ves"),
    ("benchmarks", "Benchmarks", "Benchmarks of Ves"),
    ("ecosystem", "Ecosystem", "The ecosystem of Ves"),
    ("targets", "Targets", "Targets of Ves"),
    ("sponsor", "Sponsor", "Sponsor Ves"),
    ("results", "", "Every benchmark result of Ves"),
]
if (DATA / "works.json").exists():
    PAGES.append(("works", "", "What works in Ves"))
if (ROOT / "bench" / "math.json").exists():
    PAGES.append(("math", "", "The math library of Ves"))

HEAD = """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="dark">
<meta name="theme-color" content="#07080a">
<meta name="description" content="{about}">
<meta property="og:title" content="{title}">
<meta property="og:description" content="{about}">
<meta property="og:image" content="https://kothar-systems.github.io/veslang-website/web/img/card.jpg">
<title>{title}</title>
<link rel="icon" href="{up}web/logo/favicon.svg" type="image/svg+xml">
<link rel="preload" href="{up}web/fonts/GeistSerifVF.woff2" as="font" type="font/woff2" crossorigin>
<link rel="preload" href="{up}web/fonts/IBMPlexMono-Regular.woff2" as="font" type="font/woff2"
crossorigin>
<link rel="preload" href="{up}web/fonts/RobotoVF.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="{up}{style}">
</head>
<body class="page-{kind}">
<a class="skip" href="#main">Skip to the text</a>
<header class="top">
<div class="wrap">
<a class="brand" href="{up}index.html"><img src="{up}web/logo/ves-word.svg" alt="Ves" width="88"
height="40"></a>
<button class="menu-button" type="button" popovertarget="menu" aria-label="Menu">
<svg viewBox="0 0 26 18" width="26" height="18" aria-hidden="true">
<path class="closed" d="M0 1h26M0 9h26M0 17h26"/>
<path class="opened" d="M9 1l16 16M25 1L9 17"/>
</svg>
</button>
<nav id="menu" popover aria-label="Site">
{nav}
</nav>
</div>
</header>
"""

FOOT = """<footer class="foot">
<div class="wrap">
<div>
<img src="{up}web/logo/ves-seal.svg" alt="" width="150" height="150">
<p>Ves is closed source and there's no release yet.</p>
</div>
<nav aria-label="Ves">
<p>Ves</p>
<a href="{up}index.html">Front page</a>
<a href="{up}why.html">Why Ves</a>
<a href="{up}sponsor.html">Sponsor</a>
</nav>
<nav aria-label="Technical">
<p>Technical</p>
<a href="{up}benchmarks.html">Benchmarks</a>
<a href="{up}ecosystem.html">Ecosystem</a>
<a href="{up}targets.html">Targets</a>
<a href="{up}works.html">What works</a>
<a href="{up}math.html">Math results</a>
</nav>
<nav aria-label="Developers">
<p>Developers</p>
<a href="{up}guide/index.html">Guide</a>
<a href="{up}guide/start.html">The first ten minutes</a>
<a href="{up}guide/best.html">Best features</a>
<a href="{up}guide/library.html">Standard library</a>
<a href="{up}guide/errors.html">Error codes</a>
</nav>
</div>
</footer>
</body>
</html>
"""

ABOUT = (
    "Ves is a language for firmware, from watches to spacecraft. Twelve bugs that C lets through, "
    "and what Ves says about each one."
)


def errors():
    out = {}

    for line in (ROOT / "guide" / "errors.txt").read_text().splitlines():
        if line.startswith("V"):
            code, text = line.split(" ", 1)
            out[code] = text

    return out


ERRORS = errors()


def inline(text):
    return re.sub(r"`([^`]+)`", r"<code>\1</code>", html.escape(text, quote=False))


def numbers(text):
    out = set()

    for part in (text or "").split(","):
        if "-" in part:
            first, last = part.split("-")
            out.update(range(int(first), int(last) + 1))
        elif part:
            out.add(int(part))

    return out


def program(name, lines=None):
    path = ROOT / name if "/" in name else ROOT / "programs" / name
    text = path.read_text().rstrip("\n").split("\n")

    if lines:
        spans = [tuple(map(int, span.split("-"))) for span in lines.split(",")]

        return "\n\n".join("\n".join(text[first - 1:last]) for first, last in spans)

    return "\n".join(text)


SAID = {
    "dma-c": "<b>It builds.</b> GCC 14.2 gives no warning. You get whatever was in the buffer "
    "before.",
    "dma-ves": "<b>It won't build.</b><pre><code>error[V1001]: frame is inside a DMA token\n"
    "and may still be written</code></pre>",
    "c": "<b>It builds.</b> GCC 14.2 gives no warning, even with <code>-Wall</code> "
    "<code>-Wextra</code> "
    "<code>-Wconversion</code> <code>-Wstrict-overflow=5</code> and <code>-fanalyzer</code>.",
    "cpp": "<b>It builds.</b> G++ 14.2 gives no warning, even with <code>-Wall</code> "
    "<code>-Wextra</code> "
    "<code>-Wconversion</code> and <code>-Wstrict-overflow=5</code>.",
    "asm": "<b>It builds.</b> An assembler never looks at values.",
    "ves": "<b>It won't build.</b><pre><code>"
    '<span class="tl bad">error[V0501]: -limit may not fit in i32</span>'
    '<span class="tl">-limit is -2147483647..2147483648</span>'
    '<span class="tl">i32 holds -2147483648..2147483647</span></code></pre>',
}


TODAY = json.loads((ROOT / "guide" / "today.json").read_text())


def listing(
    language,
    source,
    title="",
    mark="",
    stop="",
    up="",
    said="",
    level="",
    today=None,
):
    """One listing with its title, marked lines and the error that stops it."""
    today = today or {}
    marked = numbers(mark)
    foot = ""
    kind = "code output" if language == "out" else "code"

    if stop:
        code, line = stop.split(":")
        marked.add(int(line))
        kind += " stopped"
        link = f'<a href="{up}guide/errors.html#{code}">{code}</a>'
        foot = (
            f'<p class="stop">The build stops on line {line} with {link}, '
            f"{inline(ERRORS[code])}.</p>"
        )

        if today.get("says"):
            words = tool_lines(today["says"]).replace(code, link, 1)
            foot = f'<div class="said"><b>The build stops on line {line}.</b>{words}</div>'

    if said:
        foot = f'<div class="said">{SAID[said]}</div>'
        kind += " stopped" if said.endswith("ves") else ""

    if re.search(r"\bLinux::|\bStd(?:in|out)\b", source) and title == "src/main.ves":
        foot += (
            '<p class="yet">This is a program for your computer. Make its project with '
            "<code>ves new</code> and a name, and no board.</p>"
        )

    if level:
        foot += (
            f'<p class="yet">Write <code>proof = {level}</code> in <code>build.ves</code> '
            "for this one.</p>"
        )

    if "needs" in today:
        names = [f"<code>{html.escape(one)}</code>" for one in today["needs"]]
        several = "s" if len(names) > 1 else ""
        joined = " and ".join(filter(None, [", ".join(names[:-1]), names[-1]]))
        foot += f'<p class="yet">This goes on from the listing{several} of {joined} above.</p>'

    if today.get("verdict") == "not yet":
        foot += '<p class="yet">Version 6 doesn\'t build this one yet.</p>'

    head = f"<figcaption>{html.escape(title)}</figcaption>" if title else ""
    body = highlight(source, language, marked)

    foot = whole_switch(body) + foot

    return (
        f'<figure class="{kind}">{head}<pre tabindex="0"><code>{body}</code></pre>{foot}</figure>'
    )


CASES = json.loads((ROOT / "cases" / "cases.json").read_text())
SPOKEN = json.loads((ROOT / "cases" / "said.json").read_text())


def tool_lines(lines):
    """A tool's own words, one line each, with the error in red."""
    out = []

    for line in lines:
        if line.startswith("at src/"):
            continue

        kind = "tl bad" if line.startswith("error") else "tl"
        out.append(f'<span class="{kind}">{html.escape(line, quote=False)}</span>')

    return "<pre><code>" + "".join(out) + "</code></pre>"


def case_listing(name, kind, part):
    """One program of a case with what the tools said about it."""
    spoken = SPOKEN[name].get(kind, {})
    source = program(f"cases/{name}/{part['file']}", part.get("lines"))

    if kind == "bug":
        said = f"<b>{part['note']}</b>"

        if "output" in spoken:
            said += tool_lines(spoken["output"].split("\n"))
    elif kind == "stop":
        said = f"<b>{part['note']}</b>" + tool_lines(part.get("says") or spoken["says"])
    else:
        said = f"<b>{part['note']}</b>"

        if "output" in spoken:
            said += tool_lines(spoken["output"].split("\n"))

    language = {".c": "c", ".adb": "ada", ".ves": "ves"}[pathlib.Path(part["file"]).suffix]
    body = highlight(source, language, numbers(part.get("mark", "")))
    look = {"bug": "code", "stop": "code stopped", "fix": "code fixed"}[kind]
    spoken_name = {"bug": "C code", "stop": "Ves code", "fix": "Ves code, corrected"}[kind]

    return (
        f'<figure class="{look}"><pre tabindex="0" role="region" aria-label="{spoken_name}">'
        f'<code>{body}</code></pre>'
        f'<div class="said">{said}</div></figure>'
    )


def case(name):
    """The C beside the Ves, with the corrected Ves on a second tab."""
    parts = CASES[name]
    left = (
        f'<div class="tabs"><span class="tab">C</span>'
        f'<div class="pane open">{case_listing(name, "bug", parts["bug"])}</div></div>'
    )

    if "stop" not in parts:
        right = (
            f'<div class="tabs"><span class="tab">Ves</span>'
            f'<div class="pane open">{case_listing(name, "fix", parts["fix"])}</div></div>'
        )

        return f'<div class="pair proof">{left}{right}</div>'

    tabs = (
        f'<input type="radio" name="{name}" id="{name}-stop" checked>'
        f'<label for="{name}-stop">Ves</label>'
        f'<input type="radio" name="{name}" id="{name}-fix">'
        f'<label for="{name}-fix">The fix</label>'
    )
    panes = "".join(
        f'<div class="pane">{case_listing(name, kind, parts[kind])}</div>'
        for kind in ("stop", "fix")
    )
    right = f'<div class="tabs" role="group" aria-label="Ves">{tabs}{panes}</div>'

    return f'<div class="pair proof">{left}{right}</div>'


BUGS = [
    ("key", "why", "A compare that leaks the key"),
    ("boeing787", "index", "A counter that runs out"),
    ("thruster", "index", "A wait with no end"),
    ("chip", "index", "A buffer read during DMA"),
    ("orbiter", "index", "Two units mixed"),
    ("server", "index", "A length from outside"),
    ("motor", "why", "Two drivers on one pin"),
    ("brake", "why", "A command nobody handled"),
    ("hits", "why", "A plain variable shared with an interrupt"),
    ("brackets", "why", "Recursion with no limit"),
    ("watch", "index", "A light left on"),
    ("flags", "why", "Two operators in the wrong order"),
]


WORKS_GROUPS = {
    "Rules and proofs": [
        "Types with rules", "Units and frames", "Single owner", "Generators", "Data from outside",
        "Bits from raw memory",
    ],
    "Reactors and faults": [
        "Reactors", "Lost updates", "Deadlines", "Faults and restarts", "Journals",
        "Pins and devices", "Watchdog",
    ],
    "Boards and devices": [
        "Startup", "Bare RISC-V", "UART", "DMA with", "Log over USB", "Wheel encoder",
        "Sensor drivers",
    ],
    "Secrets": [
        "Cryptography", "Secrets never", "Secrets are cleared", "`Boot::jump`", "A secret becomes",
        "A raw read",
    ],
    "Numbers": [
        "Floats", "Math functions", "Whole number", "Numbers to text", "Random numbers",
        "Vector loops",
    ],
    "Machine code and limits": [
        "Tail recursion", "Calls of C", "`asm` blocks", "`reserve`", "Regions for", "Stack",
        "Cycles", "Bytes",
        "Energy", "Values the compiler",
    ],
    "The compiler and its tools": [
        "`ves check`", "`ves run`", "`ves put`", "`ves show`", "`ves explain`", "`ves new`",
        "`ves serve`",
        "Grammar", "The compiler", "Refusing wrong", "Right machine code",
    ],
}

WORKS_ANCHORS = {"Lost updates": "gap", "Journals": "journals"}


def whole_names(text):
    return re.sub(r"\b(RISC-V|Arm) (32|64)\b", r'<span class="s">\1 \2</span>', inline(text))


def works_cell(text):
    """A cell of the report with a capital at its start and each processor's name on one line."""
    text = whole_names(text)

    return text if text.startswith(("<", "x86")) else text[:1].upper() + text[1:]


def works_groups():
    """The rows of works.json by subject, each group with the parts that lack nothing first."""
    rows = json.loads((DATA / "works.json").read_text())["rows"]
    held = {name: [] for name in [*WORKS_GROUPS, "Other parts", "Not there yet"]}

    for row in rows:
        homes = [
            name for name, starts in WORKS_GROUPS.items() if row["part"].startswith(tuple(starts))
        ]
        home = homes[0] if homes else "Other parts"
        held[home if row["works on"] else "Not there yet"].append(row)

    return {
        name: sorted(parts, key=lambda row: bool(row["missing"]))
        for name, parts in held.items()
        if parts
    }


def works_tally(parts):
    whole = sum(not row["missing"] for row in parts)
    gaps = len(parts) - whole

    if not any(row["works on"] for row in parts):
        return f"{len(parts)} parts"

    return ", ".join(
        filter(None, [whole and f"{whole} with no gap", gaps and f"{gaps} with a gap"])
    )


def works_anchor(name):
    return "missing" if name == "Not there yet" else slug(name)


def works_jump():
    items = "".join(
        f'<li><a href="#{works_anchor(name)}">{name}</a><span>{works_tally(parts)}</span></li>'
        for name, parts in works_groups().items()
    )

    return f'<ul class="jump">{items}</ul>'


def works_part(row):
    anchor = next((f' id="{name}"' for start, name in WORKS_ANCHORS.items()
                   if row["part"].startswith(start)), "")
    on = f"<p class=\"on\">For {whole_names(row['works on'])}</p>" if row["works on"] else ""
    test = f"<p>{works_cell(row['proven by'])}</p>" if row["proven by"] else ""
    lacks = f"<b>Missing</b>{works_cell(row['missing'])}" if row["missing"] else ""
    lacks = f'<p class="lacks">{lacks}</p>' if lacks else ""

    return (
        f'<div class="part"{anchor}><div><h3>{works_cell(row["part"])}</h3>{on}</div>'
        f"<div>{test}{lacks}</div></div>"
    )


def works_list():
    return "\n".join(
        f'<details class="group" id="{works_anchor(name)}" open><summary><h2>{name}</h2>'
        f"<span>{works_tally(parts)}</span></summary>"
        + "\n".join(map(works_part, parts))
        + "</details>"
        for name, parts in works_groups().items()
    )


def works_count(kind="all"):
    rows = json.loads((DATA / "works.json").read_text())["rows"]
    kinds = {
        "all": rows,
        "whole": [row for row in rows if not row["missing"]],
        "gap": [row for row in rows if row["missing"] and row["works on"]],
        "none": [row for row in rows if not row["works on"]],
    }

    return str(len(kinds[kind]))


def works_figure():
    """The count of simulated power cuts, if the row on journals still gives it with 0 wrong."""
    rows = json.loads((DATA / "works.json").read_text())["rows"]
    text = " ".join(row["proven by"] for row in rows if row["part"].startswith("Journals"))
    found = re.search(r"([\d,]+) cuts and [\d,]+ histories, 0 wrong", text)

    if not found:
        return ""

    return (
        f'<a class="figure" href="#journals"><b>{found.group(1)}</b>'
        "<span>simulated power cuts during a flash write or erase, 0 wrong</span></a>"
    )


def works_when():
    return json.loads((DATA / "works.json").read_text())["when"]


def verdict_table(here):
    """What five languages do with the same twelve bugs, as cases/run.py found it."""
    heads = ["C", "C++", "Rust", "Ada", "Ves"]
    out = ["<tr><th>Bug</th>" + "".join(f"<th>{one}</th>" for one in heads) + "</tr>"]

    for name, page, words in BUGS:
        spoken = SPOKEN[name]
        found = [spoken[kind]["verdict"] for kind in ("c", "cpp", "rs", "adb")]
        found.append("Won't build" if "stop" in spoken else "Cleans up")
        cells = "".join(
            f'<td class="{"let" if one == "Builds" else "got"}" data-in="{head}">{one}</td>'
            for head, one in zip(heads, found)
        )
        link = f"#{name}" if page == here else f"{page}.html#{name}"
        out.append(f'<tr><td><a href="{link}">{words}</a></td>{cells}</tr>')

    return '<table class="rows verdicts">' + "\n".join(out) + "</table>"


LIBRARY = json.loads((DATA / "library.json").read_text())


def library_families():
    """The families of the library with the suites first, then what is still to come."""
    families = sorted(LIBRARY["there"], key=lambda family: family["title"] != "Suites")

    for title, planned in (("Being written", False), ("Planned", True)):
        rows = [row for row in LIBRARY["coming"] if row["planned"] == planned]
        families.append({"title": title, "rows": rows})

    return [family for family in families if family["rows"]]


def module_name(row, up):
    name = " ".join(f"<code>{one.replace('::', '::<wbr>')}</code>" for one in row["name"].split())

    return f'<a href="{up}{row["link"]}">{name}</a>' if row.get("link") else name


def library_directory():
    """Every module under its family, with what it does and its functions, for the guide."""
    out = []

    for family in library_families():
        rows = []

        for row in family["rows"]:
            calls = " ".join(f"<code>{one}</code>" for one in row.get("functions", "").split())
            calls = f'<span class="calls">{calls}</span>' if calls else ""
            rows.append(f'<div><dt>{module_name(row, "")}</dt>'
                        f'<dd>{inline(row["does"])}.{calls}</dd></div>')

        title = family["title"]
        out.append(f'<div class="family" id="{slug(title)}"><h3>{title}</h3>'
                   f'<dl>{"".join(rows)}</dl></div>')

    return f'<div class="directory">{"".join(out)}</div>'


def task_list():
    """What a reader wants to do, with the page that teaches it and the names it takes."""
    out = []

    for group in json.loads((DATA / "tasks.json").read_text()):
        rows = []

        for text, link, names in group["tasks"]:
            used = re.findall(r"\$ves \w+|[\w:]+", names)
            used = "".join(f"<li><code>{one.lstrip('$')}</code></li>" for one in used)
            rows.append(f'<div><dt><a href="{link}">{text}</a></dt><dd><ul>{used}</ul></dd></div>')

        title = group["title"]
        out.append(f'<div class="family"><h3>{title}</h3><dl>{"".join(rows)}</dl></div>')

    return f'<div class="directory tasks">{"".join(out)}</div>'


CREDITS = json.loads((WEB / "film" / "credits.json").read_text())


def by(name):
    """The maker of a picture, for its bottom right corner."""
    held = CREDITS[name]
    who = html.escape(held["by"])

    if "pexels.com" in held["page"]:
        number = held["page"].rstrip("/").split("/")[-1]
        who = f"by {who}, Pexels" if who else f"Pexels video {number}"

    return f'<p class="by"><a href="{held["page"]}">{who}</a></p>'


def refused():
    """How many of the twelve bugs Ves refuses, and what it does with the others."""
    others = sum("stop" not in SPOKEN[name] for name, _, _ in BUGS)
    words = "no one two three four five six seven eight nine ten eleven twelve".split()

    return f"{words[len(BUGS) - others]} and cleans up after the other {words[others]}"


def film(name, about):
    return (
        f'<div class="film"><video muted loop playsinline preload="none" aria-hidden="true" '
        f'data-wide="web/film/{name}.mp4" data-tall="web/film/{name}-tall.mp4"></video>'
        f'<picture><source media="(max-width: 800px)" srcset="web/film/{name}-tall.webp">'
        f'<img src="web/film/{name}.webp" alt="{about}" loading="lazy"></picture>{by(name)}</div>'
    )


def options(text):
    return dict(part.split("=", 1) for part in text.split() if "=" in part)


def fences(text, up):
    """Replaces each fence with a mark and gives the listings that take their place."""
    held = []

    def hold(match):
        words = match.group(1).split(" ", 1)

        if words[0] == "case":
            held.append(case(words[1]))

            return f"\n\nHELD{len(held) - 1}HELD\n\n"

        opts = options(words[1]) if len(words) > 1 else {}
        source = whole = match.group(2)

        if "run" in opts:
            source = (ROOT / "programs" / opts["run"] / "output.txt").read_text()

        if "file" in opts:
            source = program(opts["file"], opts.get("lines"))
            whole = program(opts["file"])

        key = hashlib.sha1(whole.rstrip("\n").encode()).hexdigest()[:12]
        held.append(
            listing(
                words[0], source, opts.get("title", ""), opts.get("mark", ""),
                opts.get("stop", ""), up, level=opts.get("level", ""), today=TODAY.get(key),
            )
        )

        return f"\n\nHELD{len(held) - 1}HELD\n\n"

    text = re.sub(r"^```(\S+[^\n]*)\n(.*?)^```$", hold, text, flags=re.S | re.M)

    return text, held


def slug(text):
    text = re.sub(r"<.*?>", "", text)

    return re.sub(r"[^a-z0-9]+", "-", html.unescape(text).lower()).strip("-")


def error_tables():
    out = []

    for line in (ROOT / "guide" / "errors.txt").read_text().splitlines():
        if line.startswith("## "):
            if out:
                out.append("</dl>")

            out.append(f"<h2>{html.escape(line[3:])}</h2>\n<dl class=\"codes\">")
        else:
            code, text = line.split(" ", 1)
            text = inline(text[0].upper() + text[1:])
            out.append(f'<div id="{code}"><dt>{code}</dt><dd>{text}.</dd></div>')

    return "\n".join(out + ["</dl>"])


def chapter(name):
    text = (ROOT / "guide" / f"{name}.md").read_text()
    title = re.match(r"# (.*)\n", text).group(1)
    about = re.search(r"^> (.*)\n", text, re.M).group(1)
    text = re.sub(r"\A# .*\n> .*\n", "", text)

    for kind in ("builds", "stops"):
        count = sum(one["verdict"] == kind for one in TODAY.values())
        text = text.replace(f"TODAY_{kind.upper()}", str(count))

    text, held = fences(text, "../")
    body = markdown.markdown(text, extensions=["tables", "sane_lists"])
    body = re.sub(r"<code>[^<]*</code>", lambda found: found.group().replace("\\|", "|"), body)
    body = body.replace("<table>", '<div class="scroll"><table>').replace(
        "</table>", "</table></div>"
    )
    body = re.sub(
        r"<table>(?=\s*<thead>\s*<tr>(?:(?!</tr>).)*<th>(?:Chapter|Example)</th>\s*</tr>)",
        '<table class="index">', body, flags=re.S,
    )
    body = re.sub(r"<p>HELD(\d+)HELD</p>", lambda found: held[int(found.group(1))], body)
    body = body.replace("<p>@@errors@@</p>", error_tables())
    body = body.replace("<p>@@library@@</p>", library_directory())
    parts = []

    def head(match):
        anchor = slug(match.group(1))
        parts.append((anchor, re.sub(r"<.*?>", "", match.group(1))))

        return f'<h2 id="{anchor}"><a href="#{anchor}">{match.group(1)}</a></h2>'

    body = re.sub(r"<h2>(.*?)</h2>", head, body)

    return {"name": name, "title": title, "about": about, "body": body, "parts": parts}


def contents():
    groups = []
    lines = (ROOT / "guide" / "contents.txt").read_text().splitlines()

    for group, names in zip(lines[::2], lines[1::2]):
        groups.append((group, [chapter(name) for name in names.split()]))

    return groups


def site_nav(current, up):
    out = []

    for name, label, _ in PAGES[1:]:
        if not label:
            continue

        if name == "sponsor":
            here = ' aria-current="page"' if current == "guide" else ""
            out.append(f'<a href="{up}guide/index.html"{here}>Guide</a>')

        here = ' aria-current="page"' if current == name else ""
        out.append(f'<a href="{up}{name}.html"{here}>{label}</a>')

    return "\n".join(out)


def labelled(body):
    """Gives each cell of a folding table the name of its column."""

    def table(match):
        heads = [
            re.sub(r"<.*?>", "", head).replace('"', "&quot;")
            for head in re.findall(r"<th\b[^>]*>(.*?)</th>", match.group(0), re.S)
        ]

        def row(line):
            names = iter(heads)

            return re.sub(
                r"<td\b", lambda _: f'<td data-in="{next(names, "")}"', line.group(0)
            )

        return re.sub(r"<tr\b.*?</tr>", row, match.group(0), flags=re.S)

    tables = r'<table(?: class="figures(?: four| calls)?")?>.*?</table>'

    return re.sub(tables, table, body, flags=re.S)


def stamped(name):
    """The file with a mark of its content, so a browser never pairs a page with an older copy."""
    return f"web/{name}?v={hashlib.sha1((WEB / name).read_bytes()).hexdigest()[:8]}"


def script_tag(name, up):
    index = f' data-index="{up}{stamped("search.js")}"' if name == "find.js" else ""

    return f'<script src="{up}{stamped(name)}"{index} defer></script>\n'


def frame(title, kind, current, body, up="", about=ABOUT, scripts=()):
    head = HEAD.format(
        title=html.escape(title), kind=kind, nav=site_nav(current, up), up=up,
        about=html.escape(about), style=stamped("style.css"),
    )
    foot = FOOT.format(up=up)
    body = re.sub(r"<code>([^<]{1,24})</code>", r'<code class="s">\1</code>', body)
    body = re.sub(r"(<code>[^<]*?)(--\w+)", r'\1<span class="s">\2</span>', body)
    tags = "".join(script_tag(name, up) for name in ("menu.js", *scripts))

    return head + typeset(labelled(body)) + tags + typeset(foot)


def side(groups, current):
    out = []

    for group, chapters in groups:
        label = f"in-{slug(group)}"
        out.append(f'<p id="{label}">{group}</p>\n<ul aria-labelledby="{label}">')

        for one in chapters:
            here = one["name"] == current
            attr = ' aria-current="page"' if here else ""
            item = f'<li><a href="{one["name"]}.html"{attr}>{one["title"]}</a>'

            if here and one["parts"] and one["name"] != "errors":
                subs = "".join(
                    f'<li><a href="#{anchor}">{title}</a></li>' for anchor, title in one["parts"]
                )
                item += f"\n<ul>{subs}</ul>"

            out.append(item + "</li>")

        out.append("</ul>")

    return "\n".join(out)


def turn(kind, one):
    label = "Previous" if kind == "prev" else "Next"

    if not one:
        return "<span></span>"

    return (
        f'<a class="{kind}" href="{one["name"]}.html"><span>{label}</span>'
        f'{one["title"]}</a>'
    )


GUIDE_SCRIPTS = ("guide.js", "find.js", "copy.js")


def write_guide(groups):
    flat = [one for _, chapters in groups for one in chapters]

    for place, one in enumerate(flat):
        before = flat[place - 1] if place else None
        after = flat[place + 1] if place + 1 < len(flat) else None
        nav = side(groups, one["name"])
        body = f"""<div class="book wrap">
<aside class="side">
<div class="find">
<label for="find">Search the guide</label>
<input id="find" type="search" placeholder="Press / to search" autocomplete="off">
<ol id="found" hidden></ol>
</div>
<details class="toc" open>
<summary>Contents</summary>
<nav aria-label="Guide">
{nav}
</nav>
</details>
</aside>
<main id="main">
<h1>{one["title"]}</h1>
<p class="about">{inline(one["about"])}</p>
{one["body"]}
<nav class="turn" aria-label="Chapters">
{turn("prev", before)}
{turn("next", after)}
</nav>
</main>
</div>
"""
        title = f'{one["title"]}, Ves guide'
        page = frame(title, "guide", "guide", body, "../", one["about"], GUIDE_SCRIPTS)
        (ROOT / "guide" / f'{one["name"]}.html').write_text(page)


SEARCH_WORDS = json.loads((ROOT / "data" / "search_words.json").read_text())


def search_rows(chapter):
    """One row for each section: chapter, section, link, text and the words of other languages."""
    parts = re.split(r'<h2 id="([^"]+)">.*?</h2>', chapter["body"])
    sections = [("", chapter["about"] + " " + parts[0]), *zip(parts[1::2], parts[2::2])]
    names = dict(chapter["parts"])
    rows = []

    for anchor, body in sections:
        link = chapter["name"] + ".html" + (f"#{anchor}" if anchor else "")
        plain = html.unescape(re.sub(r"<[^>]+>", " ", body))
        text = " ".join(plain.split())
        rows.append([chapter["title"], html.unescape(names.get(anchor, "")), link, text,
                     SEARCH_WORDS.get(link, "")])

    return rows


def write_search(groups):
    index = [row for _, chapters in groups for one in chapters for row in search_rows(one)]
    index += [
        ["Error codes", code, f"errors.html#{code}", text.replace("`", ""), ""]
        for code, text in ERRORS.items()
    ]
    lost = SEARCH_WORDS.keys() - {row[2] for row in index}

    if lost:
        raise SystemExit(f"data/search_words.json names no section: {sorted(lost)}")

    rows = ",\n".join(json.dumps(row, ensure_ascii=False) for row in index)
    (WEB / "search.js").write_text(f"window.VES_INDEX = [\n{rows}\n];\n")


def guide_list(groups):
    out = []

    for group, chapters in groups:
        items = " ".join(
            f'<a href="guide/{one["name"]}.html">{one["title"]}</a>' for one in chapters
        )
        out.append(f'<tr><td>{group}</td><td class="chapters">{items}</td></tr>')

    return "\n".join(out)


BUILD_TIMES = json.loads((ROOT / "bench" / "buildtime.json").read_text())

SIZED = ROOT / "bench" / "version6_sizes.json"
SIZES = json.loads(SIZED.read_text()) if SIZED.exists() else {}
PARTS = {
    "count": benchmarks.count,
    "speed": benchmarks.speed_table,
    "jobs": benchmarks.job_list,
    "build-time": lambda: benchmarks.bars(
        sorted(
            [
                ("Ves", "with its checks", BUILD_TIMES["Ves"]),
                ("C", "GCC -O2", BUILD_TIMES["C GCC -O2"]),
                ("C++", "GCC -O2", BUILD_TIMES["C++ GCC -O2"]),
                ("Ada", "GNAT -O2", BUILD_TIMES["Ada GNAT -O2"]),
                ("C", "Clang -O2", BUILD_TIMES["C Clang -O2"]),
                ("Rust", "opt-level=3", BUILD_TIMES["Rust opt-level=3"]),
            ],
            key=lambda bar: bar[2],
        ),
        "s",
        is_speed=True,
    ),
    "since": benchmarks.since_table,
    "time": benchmarks.time_table,
    "time-pairs": benchmarks.time_pairs,
    "time-mean": benchmarks.time_mean,
    "library-cost": benchmarks.cost_table,
    "program-size": benchmarks.size_table,
    "all-targets": targets.target_table,
    "planned-targets": targets.planned_lists,
    "target-count": lambda: str(targets.count()),
    "target-count-six": lambda: targets.count_word("six"),
    "works-jump": works_jump,
    "works-list": works_list,
    "works-figure": works_figure,
    "works-count": works_count,
    "works-count-whole": lambda: works_count("whole"),
    "works-count-gap": lambda: works_count("gap"),
    "works-count-none": lambda: works_count("none"),
    "works-when": works_when,
    "refused": refused,
    "tasks": task_list,
    "library-count": lambda: str(sum(
        len(row["name"].split()) for family in LIBRARY["there"] for row in family["rows"]
    )),
    "cluster": benchmarks.cluster,
    "math-few": benchmarks.math_few,
    "math-functions": benchmarks.math_functions,
    "math-work": benchmarks.math_work,
    "math-time": benchmarks.math_time_table,
    "math-time-said": benchmarks.describe_math_time,
    "math-count": benchmarks.math_count,
    "angle-missed": benchmarks.angle_missed,
    "angle-work": benchmarks.angle_work,
    "text-any": lambda: benchmarks.text_work("any"),
    "text-short": lambda: benchmarks.text_work("short"),
    "text-size": benchmarks.text_size,
    "math-c-right": benchmarks.math_c_right,
    "math-c-faster": benchmarks.math_c_faster,
    "compiler-mb": lambda: f'{(SIZES["compiler"] + SIZES["library"]) / 1_000_000:.1f}',
    "compiler-size": lambda: benchmarks.bars(
        [
            (
                ("Ves", "with its library", SIZES["compiler"] + SIZES["library"])
                if SIZES else ("Ves", "all 32 targets", 507072)
            ),
            ("GCC", "C and C++ for Arm", 74693504),
            ("Rust", "rustc and LLVM", 372982480),
        ],
        "bytes",
    ),
    "hello-size": lambda: benchmarks.bars(
        [
            ("Ves", "", SIZES["hello"]) if SIZES else ("Ves", "first compiler", 288),
            ("C", "GCC, static", 676288),
            ("Ada", "GNAT, static", 1109272),
            ("Rust", "static", 1119664),
            ("C++", "GCC, static", 1799368),
        ],
        "bytes",
    ),
}


def macro(match, groups):
    words = match.group(1).split(" ", 2)

    if words[0] == "guide":
        return guide_list(groups)

    if words[0] in PARTS:
        return PARTS[words[0]]()

    if words[0] == "verdicts":
        return verdict_table(words[1])

    if words[0] == "case":
        return case(words[1])

    if words[0] == "film":
        return film(words[1], words[2])

    if words[0] == "by":
        return by(words[1])

    if words[0] == "mark":
        return (WEB / "logo" / words[1]).read_text().strip()

    opts = options(match.group(1))
    source = program(words[1], opts.get("lines"))
    title = opts.get("title", "").replace("_", " ")
    tried = TODAY.get(hashlib.sha1(source.rstrip("\n").encode()).hexdigest()[:12], {})

    return listing(
        words[0], source, title, opts.get("mark", ""), opts.get("stop", ""),
        said=opts.get("said", ""), today={"says": tried.get("says")},
    )


SCRIPTS = {
    "index": ("stars.js", "globe.js", "front.js"),
    "why": ("stars.js", "front.js", "copy.js"),
    "ecosystem": ("stars.js", "ecosystem.js", "copy.js"),
    "targets": ("front.js",),
    "benchmarks": ("stars.js", "race.js"),
    "sponsor": ("stars.js", "globe.js", "front.js"),
    "works": ("stars.js", "works.js"),
    "math": ("stars.js", "race.js"),
    "results": ("results-data.js", "results.js"),
}


def write_pages(groups):
    for name, _, title in PAGES:
        text = (ROOT / "pages" / f"{name}.html").read_text()
        body = re.sub(r"\{\{([^}]+)\}\}", lambda match: macro(match, groups), text)
        scripts = SCRIPTS.get(name, ())
        here = "benchmarks" if name == "results" else name
        page = frame(title, name, here, body, scripts=scripts)
        (ROOT / f"{name}.html").write_text(page)


def write_missing():
    """GitHub serves this page at any depth, so its links start at the root of the site."""
    body = (ROOT / "pages" / "404.html").read_text()
    page = frame("No such page, Ves", "missing", "", body, "/veslang-website/")
    (ROOT / "404.html").write_text(page)


def write_benchmarks():
    benchmarks.write_index()
    (ROOT / "results").mkdir(exist_ok=True)

    for job, (title, about) in benchmarks.JOBS.items():
        page = frame(
            f"{title}, Ves benchmarks", "job", "benchmarks", benchmarks.job_page(job), "../", about,
            ("race.js", "copy.js"),
        )
        (ROOT / "results" / f"{job}.html").write_text(page)


def main():
    groups = contents()
    write_search(groups)
    write_guide(groups)
    write_benchmarks()
    write_pages(groups)
    write_missing()


if __name__ == "__main__":
    main()
