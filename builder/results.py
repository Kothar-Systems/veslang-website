"""The results of the benchmarks and how to pick from them."""

from builder.figures import format_number
from builder.paths import BENCH, read_json


def read_rows(name):
    return read_json(BENCH / name)


RESULTS = read_rows("results.json") + read_rows("version6.json")


def count_results():
    return format_number(len(RESULTS))


def count_work(row):
    """Instructions, or clock cycles on the two Arduinos. A build that nobody counted has none."""
    return row.get("instructions", row.get("cycles"))


def count_bytes(row):
    return row["bytes"]


def pick_rows(**wanted):
    """The results where each field named has the value given."""
    return [row for row in RESULTS if all(row[field] == wanted[field] for field in wanted)]
