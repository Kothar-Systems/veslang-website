"""Reads the results that bench/run.py stored."""

import json

from project_folders import HERE


def read_gcc_counts():
    """The instructions of each job in C with GCC -O2, by job and platform."""
    rows = json.loads((HERE / "results.json").read_text())

    return {
        (row["job"], row["platform"]): row["instructions"]
        for row in rows
        if row["mode"] == "GCC -O2" and row["language"] == "C" and "instructions" in row
    }
