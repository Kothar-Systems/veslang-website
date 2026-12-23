"""Writes and builds the projects in Ves that the scripts measure."""

import os
import pathlib

from commands import run_command

HERE = pathlib.Path(__file__).resolve().parent
VES = os.environ.get("VES", "ves")

BUILD = """build: Project = Project {
    entry = "src/main.ves",
    target = %s,
    proof = Errors,
}

"""


def write_project(folder, target, files):
    (folder / "src").mkdir(parents=True, exist_ok=True)
    (folder / "build.ves").write_text(BUILD % target)

    for name, text in files.items():
        (folder / "src" / name).write_text(text)


def write_job_project(folder, target, job, main_file="six.ves"):
    """A benchmark job behind one of the main programs in the start folder."""
    files = {
        "main.ves": (HERE / "start" / main_file).read_text(),
        "job.ves": (HERE / job / "six.ves").read_text(),
    }

    write_project(folder, target, files)


def build_project(folder):
    run_command([VES, "build", folder])

    return folder / "build" / "program"
