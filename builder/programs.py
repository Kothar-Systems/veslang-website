"""The source text of the programs that the pages show."""

from builder.paths import ROOT


def read_program(name, spans=None):
    """`spans` picks lines, such as 1-4,9-12. A name with no folder lies in programs/."""
    folder = ROOT if "/" in name else ROOT / "programs"
    lines = (folder / name).read_text().rstrip("\n").split("\n")

    if not spans:
        return "\n".join(lines)

    excerpts = []

    for span in spans.split(","):
        first, last = map(int, span.split("-"))
        excerpts.append("\n".join(lines[first - 1:last]))

    return "\n\n".join(excerpts)
