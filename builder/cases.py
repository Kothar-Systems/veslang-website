"""The famous bugs, with what each tool said about them."""

import pathlib

from builder.highlight import highlight
from builder.listings import make_tool_lines, read_program
from builder.paths import ROOT, read_json
from builder.words import read_numbers

CASES = read_json(ROOT / "cases" / "cases.json")
SPOKEN = read_json(ROOT / "cases" / "said.json")


def make_case_listing(name, kind, part):
    """One program of a case with what the tools said about it."""
    spoken = SPOKEN[name].get(kind, {})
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


def make_verdict_table(here):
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


def count_refused():
    """How many of the twelve bugs Ves refuses, and what it does with the others."""
    others = sum("stop" not in SPOKEN[name] for name, _, _ in BUGS)
    words = "no one two three four five six seven eight nine ten eleven twelve".split()

    return f"{words[len(BUGS) - others]} and cleans up after the other {words[others]}"
