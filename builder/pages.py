"""The pages outside the guide."""

from builder.frame import frame_page
from builder.page_marks import fill_marks
from builder.paths import ROOT

TITLES = {
    "index": "Ves, the language for embedded systems",
    "why": "Why Ves",
    "benchmarks": "Benchmarks of Ves",
    "ecosystem": "The ecosystem of Ves",
    "targets": "Targets of Ves",
    "sponsor": "Sponsor Ves",
    "results": "Every benchmark result of Ves",
    "works": "What works in Ves",
    "math": "The math library of Ves",
}

SKY = ("motion", "webgl", "stars")
SCENES = ("films", "scenes")

SCRIPTS = {
    "index": (*SKY, "globe", *SCENES, "readings", "renew"),
    "why": (*SKY, *SCENES, "renew", "copy"),
    "benchmarks": (*SKY, "race"),
    "ecosystem": (*SKY, "ecosystem", "copy"),
    "targets": ("motion", *SCENES),
    "sponsor": (*SKY, "globe", *SCENES),
    "results": ("results_data", "results"),
    "works": (*SKY, "works"),
    "math": (*SKY, "race"),
}


def read_page(name):
    return (ROOT / "pages" / f"{name}.html").read_text()


def fill_pages():
    """The title and the filled body of each page, by its name."""
    return {name: (title, fill_marks(read_page(name))) for name, title in TITLES.items()}


def write_pages(pages):
    for name, (title, body) in pages.items():
        menu_name = "benchmarks" if name == "results" else name
        page = frame_page(title, name, menu_name, body, scripts=SCRIPTS[name])
        (ROOT / f"{name}.html").write_text(page)


def write_missing_page():
    """GitHub serves this page at any depth, so its links start at the root of the site."""
    body = read_page("404")
    page = frame_page("No such page, Ves", "missing", "", body, "/veslang-website/")
    (ROOT / "404.html").write_text(page)
