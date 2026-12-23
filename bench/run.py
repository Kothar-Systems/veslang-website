#!/usr/bin/env python3
"""Builds, runs and measures every benchmark, and writes the results as JSON."""

import argparse
import itertools
import json
import pathlib
import subprocess
import time
from concurrent.futures import ThreadPoolExecutor, as_completed

from builds import KINDS, build_image, build_start
from expect import JOBS, format_answer
from image_size import read_loaded_size
from machines import run_by_steps, run_in_avr_simulator, run_in_emulator
from platforms import PLATFORMS, is_avr, is_board, is_this_machine
from runtimes import build_rust_cores, write_ada_runtimes

ROUNDS = (1, 3, 9)


def count_work(platform, image, rounds, wanted_answer):
    """The instructions or cycles of a run with the right answer, or None if nothing counts them."""
    count = None
    note = None

    if is_this_machine(platform):
        answer, count = run_by_steps(image)
    elif is_avr(platform):
        answer, count = run_in_avr_simulator(platform, image)
    elif is_board(platform):
        note = image.parent / "count"
        note.unlink(missing_ok=True)
        answer = run_in_emulator(platform, image, note)
    else:
        answer = run_in_emulator(platform, image)

    if answer != wanted_answer:
        raise RuntimeError(f"{rounds} rounds gave {answer[:80]!r}, wanted {wanted_answer}")

    return int(note.read_text()) if note else count


def measure_build(work_folder, platform, kind, job, wanted_answers):
    """The size of an image and the work of one round, without the start of the program."""
    language, mode, _ = kind
    most_rounds = 3 if is_this_machine(platform) else 9
    counts = []

    for rounds in (1, most_rounds):
        image = build_image(work_folder, platform, kind, job, rounds)
        counts.append(count_work(platform, image, rounds, wanted_answers[job, rounds]))

        if rounds == 1:
            loaded_size = read_loaded_size(image)

    row = {
        "job": job,
        "platform": platform,
        "language": language,
        "mode": mode,
        "bytes": loaded_size,
    }

    if None not in counts:
        unit = "cycles" if is_avr(platform) else "instructions"
        row[unit] = round((counts[1] - counts[0]) / (most_rounds - 1))

    return row


def choose_names(names, choice):
    """The names that stand in a list with commas, or all of them for an empty list."""
    return [name for name in names if not choice or name in choice.split(",")]


def list_builds(platforms, languages, jobs):
    kinds = [kind for kind in KINDS if kind[0] in languages]

    return [
        (platform, kind, job)
        for platform, kind, job in itertools.product(platforms, kinds, jobs)
        if PLATFORMS[platform]["clang"] or "Clang" not in kind[1]
    ]


def drop_measured(builds, rows):
    measured = {(row["platform"], row["language"], row["mode"], row["job"]) for row in rows}

    return [
        (platform, kind, job)
        for platform, kind, job in builds
        if (platform, kind[0], kind[1], job) not in measured
    ]


def prepare_platforms(work_folder, platforms):
    write_ada_runtimes(work_folder)

    if any(is_avr(platform) for platform in platforms):
        build_rust_cores(work_folder)

    for platform in platforms:
        for rounds in ROUNDS:
            build_start(work_folder, platform, rounds)


def measure_builds(work_folder, builds, rows, thread_count):
    """Adds a row for each build that gives the right answers, and prints why others fail."""
    wanted_answers = {
        (job, rounds): format_answer(job, rounds) for job in JOBS for rounds in ROUNDS
    }

    with ThreadPoolExecutor(thread_count) as pool:
        waiting = {
            pool.submit(measure_build, work_folder, *build, wanted_answers): build
            for build in builds
        }

        for finished in as_completed(waiting):
            try:
                rows.append(finished.result())
            except (RuntimeError, OSError, ValueError, subprocess.TimeoutExpired) as fault:
                platform, (language, mode, _), job = waiting[finished]
                print(f"{platform} | {language} {mode} | {job} | {fault}"[:200], flush=True)
                continue

            if len(rows) % 100 == 0:
                print(len(rows), "done", flush=True)


def read_arguments():
    parser = argparse.ArgumentParser(
        description=__doc__,
        epilog="The environment names the tools: VES, COUNTER, CYCLES, STEP, GNAT and CC1PLUS. "
        "LIMIT holds the seconds an emulator may run.",
    )

    parser.add_argument("work", type=pathlib.Path, help="folder for the images, kept between runs")
    parser.add_argument("--jobs", default="", help="jobs to measure, with commas between them")
    parser.add_argument("--platforms", default="", help="platforms to measure, with commas")
    parser.add_argument("--languages", default="", help="languages to measure, with commas")
    parser.add_argument("--parallel", type=int, default=10, help="builds at the same time")
    parser.add_argument(
        "--out",
        type=pathlib.Path,
        help="JSON file for the results; what it already holds is not measured again",
    )

    return parser.parse_args()


def main():
    arguments = read_arguments()
    platforms = choose_names(PLATFORMS, arguments.platforms)
    languages = choose_names([kind[0] for kind in KINDS], arguments.languages)
    builds = list_builds(platforms, languages, choose_names(JOBS, arguments.jobs))

    arguments.work.mkdir(parents=True, exist_ok=True)
    prepare_platforms(arguments.work, platforms)
    rows = []

    if arguments.out and arguments.out.exists():
        rows = json.loads(arguments.out.read_text())
        builds = drop_measured(builds, rows)

    old_count = len(rows)
    start_time = time.time()
    measure_builds(arguments.work, builds, rows, arguments.parallel)
    seconds = time.time() - start_time
    print(f"{len(rows) - old_count} of {len(builds)} right in {seconds:.0f} s")

    if arguments.out:
        rows.sort(key=lambda row: (row["job"], row["platform"], row["language"], row["mode"]))
        arguments.out.write_text(json.dumps(rows, indent=0) + "\n")


if __name__ == "__main__":
    main()
