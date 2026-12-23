"""The famous bugs, each as C beside Ves, with what the tools said about them."""

import pathlib

from builder.highlight import highlight
from builder.paths import ROOT, read_json
from builder.programs import read_program
from builder.tabs import make_tab
from builder.tool_output import make_tool_lines
from builder.words import read_numbers

CASES = read_json(ROOT / "cases" / "cases.json")
TOOL_RESULTS = read_json(ROOT / "cases" / "said.json")
LANGUAGES = {".c": "c", ".ves": "ves"}
LOOKS = {"bug": "code", "stop": "code stopped", "fix": "code fixed"}
LABELS = {"bug": "C code", "stop": "Ves code", "fix": "Ves code, corrected"}


def quote_tool(kind, tool_result):
    """The error for a program that the build refused, or what any other program printed."""
    if kind == "stop":
        return make_tool_lines(tool_result["says"])

    if "output" in tool_result:
        return make_tool_lines(tool_result["output"].split("\n"))

    return ""


def make_case_listing(case, kind, program, tool_result):
    """`kind` is bug, stop or fix."""
    source = read_program(f"cases/{case}/{program['file']}", program.get("lines"))
    language = LANGUAGES[pathlib.Path(program["file"]).suffix]
    body = highlight(source, language, read_numbers(program.get("mark")))

    return (
        f'<figure class="{LOOKS[kind]}">'
        f'<pre tabindex="0" role="region" aria-label="{LABELS[kind]}"><code>{body}</code></pre>'
        f'<div class="said"><b>{program["note"]}</b>{quote_tool(kind, tool_result)}</div></figure>'
    )


def make_kind_listing(case, kind):
    return make_case_listing(case, kind, CASES[case][kind], TOOL_RESULTS[case][kind])


def make_single_tab(label, listing):
    return (
        f'<div class="tabs"><span class="tab">{label}</span>'
        f'<div class="pane open">{listing}</div></div>'
    )


def make_fix_tabs(case):
    tabs = make_tab(case, "stop", "Ves", is_open=True) + make_tab(case, "fix", "The fix")
    panes = "".join(
        f'<div class="pane">{make_kind_listing(case, kind)}</div>' for kind in ("stop", "fix")
    )

    return f'<div class="tabs" role="group" aria-label="Ves">{tabs}{panes}</div>'


def make_case(case):
    """The C beside the Ves. A bug that Ves cleans up by itself has no refused program."""
    c_tab = make_single_tab("C", make_kind_listing(case, "bug"))

    if "stop" in CASES[case]:
        ves_tabs = make_fix_tabs(case)
    else:
        ves_tabs = make_single_tab("Ves", make_kind_listing(case, "fix"))

    return f'<div class="pair proof">{c_tab}{ves_tabs}</div>'
