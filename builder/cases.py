"""The famous bugs, with what each tool said about them."""

import pathlib

from builder.highlight import highlight
from builder.listings import make_tool_lines, read_program
from builder.paths import ROOT, read_json
from builder.words import read_numbers

CASES = read_json(ROOT / "cases" / "cases.json")
SPOKEN = read_json(ROOT / "cases" / "said.json")


def make_case_listing(name, kind, part, spoken=None):
    """One program of a case with what the tools said about it."""
    spoken = spoken or SPOKEN[name].get(kind, {})
    source = read_program(f"cases/{name}/{part['file']}", part.get("lines"))

    if kind == "bug":
        said = f"<b>{part['note']}</b>"

        if "output" in spoken:
            said += make_tool_lines(spoken["output"].split("\n"))
    elif kind == "stop":
        said = f"<b>{part['note']}</b>" + make_tool_lines(part.get("says") or spoken["says"])
    else:
        said = f"<b>{part['note']}</b>"

        if "output" in spoken:
            said += make_tool_lines(spoken["output"].split("\n"))

    language = {".c": "c", ".adb": "ada", ".ves": "ves"}[pathlib.Path(part["file"]).suffix]
    body = highlight(source, language, read_numbers(part.get("mark", "")))
    look = {"bug": "code", "stop": "code stopped", "fix": "code fixed"}[kind]
    spoken_name = {"bug": "C code", "stop": "Ves code", "fix": "Ves code, corrected"}[kind]

    return (
        f'<figure class="{look}"><pre tabindex="0" role="region" aria-label="{spoken_name}">'
        f'<code>{body}</code></pre>'
        f'<div class="said">{said}</div></figure>'
    )


def make_case(name):
    """The C beside the Ves, with the corrected Ves on a second tab."""
    parts = CASES[name]
    left = (
        f'<div class="tabs"><span class="tab">C</span>'
        f'<div class="pane open">{make_case_listing(name, "bug", parts["bug"])}</div></div>'
    )

    if "stop" not in parts:
        right = (
            f'<div class="tabs"><span class="tab">Ves</span>'
            f'<div class="pane open">{make_case_listing(name, "fix", parts["fix"])}</div></div>'
        )

        return f'<div class="pair proof">{left}{right}</div>'

    tabs = (
        f'<input type="radio" name="{name}" id="{name}-stop" checked>'
        f'<label for="{name}-stop">Ves</label>'
        f'<input type="radio" name="{name}" id="{name}-fix">'
        f'<label for="{name}-fix">The fix</label>'
    )
    panes = "".join(
        f'<div class="pane">{make_case_listing(name, kind, parts[kind])}</div>'
        for kind in ("stop", "fix")
    )
    right = f'<div class="tabs" role="group" aria-label="Ves">{tabs}{panes}</div>'

    return f'<div class="pair proof">{left}{right}</div>'


def make_exhibit(name):
    """One program and the ways to break it, each on a tab with what the build says."""
    tabs = []
    panes = []

    for kind, part in CASES[name].items():
        checked = " checked" if kind == "fix" else ""
        tabs.append(
            f'<input type="radio" name="{name}" id="{name}-{kind}"{checked}>'
            f'<label for="{name}-{kind}">{part["tab"]}</label>'
        )
        look = "fix" if kind == "fix" else "stop"
        listing = make_case_listing(name, look, part, SPOKEN[name][kind])
        panes.append(f'<div class="pane">{listing}</div>')

    return (
        '<div class="tabs many" role="group" aria-label="The program">'
        f'{"".join(tabs + panes)}</div>'
    )


def show_program(name, kind, lines=None):
    """A program of a case that has no verdict under it."""
    source = read_program(f"cases/{name}/{kind}.ves", lines)
    body = highlight(source, "ves", set())

    return f'<figure class="code"><pre tabindex="0"><code>{body}</code></pre></figure>'


def show_slip(name, kind):
    """What the build says to a program with a mistake."""
    return make_tool_lines(SPOKEN[name][kind]["says"][:1])


def show_machine_code(name, kind):
    """The instructions that the build made of a part of a program."""
    lines = "\n".join(SPOKEN[name][kind]["machine"])

    return f'<pre class="machine"><code>{highlight(lines, "asm", set())}</code></pre>'


def read_report(name, fact):
    """A number that the build worked out for the program of an exhibit."""
    return f'{SPOKEN[name]["fix"]["report"][fact]:,}'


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
    ("flash", "index", "A memory that wears out"),
    ("watch", "why", "A light left on"),
    ("flags", "why", "Two operators in the wrong order"),
]


def make_verdict_table(here):
    """What five languages do with the same bugs, as cases/run.py found it."""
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


def count_refused():
    """How many of the bugs Ves refuses."""
    count = sum("stop" in SPOKEN[name] for name, _, _ in BUGS)

    return "no one two three four five six seven eight nine ten eleven twelve thirteen".split()[count]
