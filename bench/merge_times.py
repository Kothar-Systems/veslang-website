#!/usr/bin/env python3
"""Writes time.json with the best time of several passes, and prints how far they lie apart."""

import argparse
import json
import pathlib

from project_folders import HERE

NOTED_GAP = 0.05


def read_passes(folder):
    passes = [json.loads(path.read_text()) for path in sorted(folder.glob("time-*.json"))]

    if len(passes) < 2:
        raise SystemExit(f"{folder} needs two passes or more, named time-1.json and so on")

    return passes


def pick_best_times(passes):
    return {
        job: {build: min(one[job][build] for one in passes) for build in builds}
        for job, builds in passes[0].items()
    }


def find_gaps(passes, best_times):
    """How much longer the slowest pass of each program took than its best, the widest first."""
    gaps = [
        (max(one[job][build] for one in passes) / time - 1, job, build)
        for job, builds in best_times.items()
        for build, time in builds.items()
    ]

    return sorted(gaps, reverse=True)


def print_gaps(gaps):
    middle_gap, _, _ = gaps[len(gaps) // 2]
    print(f"half of the times change by {middle_gap:.1%} or less from pass to pass")

    for gap, job, build in gaps:
        if gap > NOTED_GAP:
            print(f"{gap:.1%} {job} {build}")


def read_arguments():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=pathlib.Path, help="folder with a time.json of each pass")

    return parser.parse_args()


def main():
    passes = read_passes(read_arguments().folder)
    best_times = pick_best_times(passes)
    print_gaps(find_gaps(passes, best_times))

    (HERE / "time.json").write_text(json.dumps(best_times, indent=1) + "\n")


if __name__ == "__main__":
    main()
