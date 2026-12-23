#!/usr/bin/env python3
"""Builds and runs each bug and writes cases/said.json."""

import argparse
import json
import pathlib
import tempfile

from commands import HERE
from other_languages import LANGUAGES, record_bug
from ves_programs import record_program

RECORDS = HERE / "said.json"


def find_cases():
    return sorted(folder.name for folder in HERE.iterdir() if any(folder.glob("*.ves")))


def record_case(name):
    """What each tool said about the programs of a case, with the C or the Ada as the bug."""
    records = {}

    with tempfile.TemporaryDirectory() as temporary:
        work_folder = pathlib.Path(temporary)

        for source in sorted((HERE / name).iterdir()):
            if source.stem == "bug" and source.suffix in LANGUAGES:
                records[source.suffix[1:]] = record_bug(source, work_folder)

            if source.suffix == ".ves" and source.name != "build.ves":
                records[source.stem] = record_program(source, work_folder)

    if "c" in records or "adb" in records:
        records["bug"] = records.get("c") or records["adb"]

    return records


def print_verdicts(name, records):
    verdicts = [records.get(kind, {}).get("verdict", "") for kind in ("c", "cpp", "rs", "adb")]
    print(f"{name:12}", " | ".join(f"{verdict:16}" for verdict in verdicts))


def read_arguments():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cases", nargs="*", help="cases to run; all without them")

    return parser.parse_args()


def main():
    names = read_arguments().cases or find_cases()
    all_records = json.loads(RECORDS.read_text()) if RECORDS.exists() else {}

    for name in names:
        all_records[name] = record_case(name)

    RECORDS.write_text(json.dumps(all_records, indent=1, sort_keys=True) + "\n")

    for name in names:
        print_verdicts(name, all_records[name])


if __name__ == "__main__":
    main()
