"""The programs that the front page takes apart."""

from builder.cases import CASES, TOOL_RESULTS, make_case_listing
from builder.highlight import highlight
from builder.programs import read_program
from builder.tabs import make_tab
from builder.tool_output import make_tool_lines


def make_exhibit(case):
    """One program and the ways to break it, each on a tab with what the build says."""
    tabs = []
    panes = []

    for kind, program in CASES[case].items():
        look = "fix" if kind == "fix" else "stop"
        listing = make_case_listing(case, look, program, TOOL_RESULTS[case][kind])

        tabs.append(make_tab(case, kind, program["tab"], is_open=(kind == "fix")))
        panes.append(f'<div class="pane">{listing}</div>')

    return (
        '<div class="tabs many" role="group" aria-label="The program">'
        f'{"".join(tabs + panes)}</div>'
    )


def show_program(case, kind, spans=None):
    source = read_program(f"cases/{case}/{kind}.ves", spans)
    body = highlight(source, "ves")

    return f'<figure class="code"><pre tabindex="0"><code>{body}</code></pre></figure>'


def show_mistake(case, kind):
    return make_tool_lines(TOOL_RESULTS[case][kind]["says"][:1])


def show_machine_code(case, kind):
    instructions = "\n".join(TOOL_RESULTS[case][kind]["machine"])

    return f'<pre class="machine"><code>{highlight(instructions, "asm")}</code></pre>'


def read_report(case, fact):
    """A number that the build worked out for a program, such as its stack in bytes."""
    return f'{TOOL_RESULTS[case]["fix"]["report"][fact]:,}'
