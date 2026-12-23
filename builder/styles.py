"""The stylesheet, joined from one file for each part of the site."""

from builder.paths import ROOT, WEB

# A later file may change what an earlier one says.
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
    folder = ROOT / "styles"
    names = {path.stem for path in folder.glob("*.css")}

    if names != set(ORDER):
        raise SystemExit(f"styles/ and ORDER differ in {sorted(names ^ set(ORDER))}")

    sheets = [(folder / f"{name}.css").read_text() for name in ORDER]
    (WEB / "style.css").write_text("\n".join(sheets))
