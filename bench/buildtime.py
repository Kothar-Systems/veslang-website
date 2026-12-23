#!/usr/bin/env python3
"""Times how long six compilers take to build all jobs, in processor seconds."""

import argparse
import json
import pathlib
import resource

from builds import KINDS, build_image, build_start
from expect import JOBS
from project_folders import HERE, build_project, write_job_project
from runtimes import write_ada_runtimes

MODES = ("GCC -O2", "Clang -O2", "opt-level=3", "GNAT -O2")
TURNS = 3


def read_processor_time():
    """The seconds that all tools started by this script took up to this point."""
    usage = resource.getrusage(resource.RUSAGE_CHILDREN)

    return usage.ru_utime + usage.ru_stime


def write_ves_projects(folder):
    project_folders = [folder / f"ves-{job}" for job in JOBS]

    for project_folder, job in zip(project_folders, JOBS):
        write_job_project(project_folder, "LinuxX86_64", job)

    return project_folders


def time_ves(project_folders):
    start_time = read_processor_time()

    for project_folder in project_folders:
        build_project(project_folder)

    return read_processor_time() - start_time


def time_kind(work_folder, kind):
    start_time = read_processor_time()

    for job in JOBS:
        build_image(work_folder, "x86-64", kind, job)

    return read_processor_time() - start_time


def time_turn(work_folder, project_folders):
    """The time of each compiler, with the parts that all builds share made before."""
    work_folder.mkdir(parents=True)
    write_ada_runtimes(work_folder)
    build_start(work_folder, "x86-64", 1)
    times = {"Ves": time_ves(project_folders)}

    for kind in KINDS:
        language, mode, _ = kind

        if mode in MODES:
            times[f"{language} {mode}"] = time_kind(work_folder, kind)

    return times


def read_arguments():
    parser = argparse.ArgumentParser(
        description=__doc__,
        epilog="The environment names the compiler VES and the folder GNAT.",
    )

    parser.add_argument("folder", type=pathlib.Path, help="empty folder for the builds")

    return parser.parse_args()


def main():
    folder = read_arguments().folder
    project_folders = write_ves_projects(folder)
    turns = [time_turn(folder / f"round-{i}", project_folders) for i in range(TURNS)]
    times = {name: round(min(turn[name] for turn in turns), 3) for name in turns[0]}

    (HERE / "buildtime.json").write_text(json.dumps(times) + "\n")
    print(times)


if __name__ == "__main__":
    main()
