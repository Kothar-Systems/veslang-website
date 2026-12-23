"""Where the sources and the built files lie."""

import json
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent
WEB = ROOT / "web"
DATA = ROOT / "data"
BENCH = ROOT / "bench"


def read_json(path):
    return json.loads(path.read_text())
