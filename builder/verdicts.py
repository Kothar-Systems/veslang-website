"""What the build says to each listing, as tools/today.py found it."""

import hashlib

from builder.paths import ROOT, read_json

VERDICTS = read_json(ROOT / "guide" / "today.json")


def find_verdict(source):
    """Gives an empty verdict for a listing that tools/today.py has not built yet."""
    key = hashlib.sha1(source.rstrip("\n").encode()).hexdigest()[:12]

    return VERDICTS.get(key, {})


def count_verdicts(kind):
    return sum(verdict["verdict"] == kind for verdict in VERDICTS.values())
