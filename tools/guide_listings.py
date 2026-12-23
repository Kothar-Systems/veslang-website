"""The Ves listings that stand between the text of the guide."""

import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parent.parent
LISTING = re.compile(r"^```ves([^\n]*)\n(.*?)^```$", re.S | re.M)


def find_chapters():
    return sorted((ROOT / "guide").glob("*.md"))


def read_listings(chapter_path):
    """The options and the source of each listing. A listing that names a file has no source."""

    for match in LISTING.finditer(chapter_path.read_text()):
        yield match.group(1), match.group(2).rstrip("\n")


def read_stop(options):
    """The error code and the line that a listing says it stops with."""
    match = re.search(r"stop=(V\d+):(\d+)", options)

    return (match.group(1), int(match.group(2))) if match else None
