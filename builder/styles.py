"""The stylesheet, joined from one file for each part of the site."""

from builder.paths import ROOT, WEB

ORDER = (
    "fonts",
    "base",
    "buttons",
    "header",
    "search",
    "hero",
    "scenes",
    "proofs",
    "rooms",
    "tables",
    "tabs",
    "exhibits",
    "lists",
    "listings",
    "highlight",
    "practice",
    "plain",
    "split",
    "lead",
    "works",
    "targets",
    "figures",
    "bars",
    "results",
    "guide",
    "guide_tables",
    "entries",
    "directory",
    "shelf",
    "cluster",
    "foot",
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
