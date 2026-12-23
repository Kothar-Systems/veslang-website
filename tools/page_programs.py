"""The Ves programs in files, each with the stop that the page showing it asks for."""

import re

from guide_listings import ROOT

PROGRAMS = ROOT / "programs"


def find_page_programs():
    pages = "".join(page.read_text() for page in sorted((ROOT / "pages").glob("*.html")))

    for path in sorted(PROGRAMS.glob("**/*.ves")):
        stop = re.search(rf"\{{\{{ves {path.name}[^}}]*(stop=\S+?)\}}", pages)
        options = " " + stop.group(1) if stop else ""

        yield path, options, path.read_text().rstrip("\n")
