#!/usr/bin/env python3
"""Times one round of each job on this machine, in nanoseconds."""

import argparse
import json
import os
import pathlib
import subprocess
import time

from builds import KINDS, build_image
from expect import JOBS
from project_folders import HERE, build_project, write_job_project
from runtimes import write_ada_runtimes
from stored_results import read_gcc_counts

TURNS = 15
INSTRUCTIONS = 80_000_000
MODES = ("GCC -O2", "GCC -O3", "Clang -O3", "opt-level=3", "GNAT -O2")


def keep_to_one_core():
    """Takes the first core of TURN_CPUS, if the queue of the machine gives some."""
    cores = os.environ.get("TURN_CPUS")

    if cores:
        os.sched_setaffinity(0, {int(cores.split(",")[0])})


def build_ves(folder, job):
    write_job_project(folder, "LinuxX86_64", job, main_file="timed.ves")

    return build_project(folder)


def make_commands(work_folder, job, rounds):
    """For each language the command that does all rounds and the one that does a single round."""
    program = build_ves(work_folder / f"ves-{job}", job)
    commands = {"Ves": ([program, str(rounds)], [program, "1"])}

    for kind in KINDS:
        language, mode, _ = kind

        if mode in MODES:
            commands[f"{language} {mode}"] = (
                [build_image(work_folder, "x86-64", kind, job, rounds)],
                [build_image(work_folder, "x86-64", kind, job, 1)],
            )

    return commands


def time_command(command):
    start_time = time.perf_counter_ns()
    done = subprocess.run(command, capture_output=True, text=True, check=True)

    return time.perf_counter_ns() - start_time, done.stdout.strip()


def time_job(commands, rounds):
    """The time of one round by language, from the shortest runs of all turns."""
    all_times = {name: [] for name in commands}
    single_times = {name: [] for name in commands}
    answers = set()

    for _ in range(TURNS):
        for name, (all_rounds, single_round) in commands.items():
            all_time, answer = time_command(all_rounds)
            single_time, _ = time_command(single_round)
            all_times[name].append(all_time)
            single_times[name].append(single_time)
            answers.add(answer)

    assert len(answers) == 1, answers

    return {
        name: round((min(all_times[name]) - min(single_times[name])) / (rounds - 1), 1)
        for name in commands
    }


def read_arguments():
    parser = argparse.ArgumentParser(
        description=__doc__,
        epilog="The environment names the compiler VES and the folder GNAT.",
    )

    parser.add_argument("folder", type=pathlib.Path, help="folder to make for the programs")
    parser.add_argument("jobs", nargs="*", help="jobs to time; all without them, for time.json")

    return parser.parse_args()


def main():
    arguments = read_arguments()
    arguments.folder.mkdir(parents=True)
    keep_to_one_core()
    write_ada_runtimes(arguments.folder)
    gcc_counts = read_gcc_counts()
    times = {}

    for job in arguments.jobs or JOBS:
        rounds = INSTRUCTIONS // gcc_counts[job, "x86-64"]
        commands = make_commands(arguments.folder, job, rounds)
        times[job] = time_job(commands, rounds)
        print(job, rounds, times[job], flush=True)

    if not arguments.jobs:
        (HERE / "time.json").write_text(json.dumps(times, indent=1) + "\n")


if __name__ == "__main__":
    main()
