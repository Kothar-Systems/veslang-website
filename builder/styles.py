"""The stylesheet, joined from one file for each part of the site."""

from builder.paths import ROOT, WEB

ORDER = (
    "fonts",
    "base",
    "header",
    "search",
    "hero",
    "scenes",
    "proofs",
    "rooms",
    "tables",
    "tabs",
    "facts",
    "points",
    "listings",
    "plain",
    "lead",
    "works",
    "targets",
    "benchmarks",
    "guide",
    "foot",
    "medium_widths",
    "ecosystem",
    "cluster",
    "small_widths",
    "directory",
    "folded_tables",
    "small_widths_of_parts",
    "low_windows",
    "motion",
)


def write_styles():
    """A later file may change what an earlier one says, so the order counts."""
    folder = ROOT / "styles"
    files = {path.stem for path in folder.glob("*.css")}

    if files != set(ORDER):
        raise SystemExit(f"styles/ and ORDER differ in {sorted(files ^ set(ORDER))}")

    parts = [(folder / f"{name}.css").read_text() for name in ORDER]
    (WEB / "style.css").write_text("\n".join(parts))
