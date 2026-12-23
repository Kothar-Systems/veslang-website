"""Builds the programs in Ves and reads what the build says about them."""

import os
import re
import shutil

from commands import run_command
from machine_code import read_machine_code

VES = os.environ.get("VES", "ves")

BUILD = """build: Project = Project {
    entry = "src/main.ves",
    target = LinuxX86_64,
    image = Image { format = ELF },
    proof = Errors,
    faults = Restart { limit = 0, within = 1s, then = Exit },
}

"""

CORRECT_PROGRAMS = {"fix", "patterns", "registers", "instructions"}
SOURCE_ECHO = re.compile(r"\s|help:|\d+ functions of|Made ")

REPORT_NUMBERS = {
    "flash": r"(\d+) of \d+ bytes of flash",
    "stack": r"(\d+) bytes in all",
    "longest": r"on input \w+: (\d+) cycles",
}


def write_project(source, folder):
    (folder / "src").mkdir(parents=True)
    shutil.copy(source, folder / "src" / "main.ves")

    own_build = source.parent / "build.ves"
    build = own_build.read_text() if own_build.exists() else BUILD
    (folder / "build.ves").write_text(build)


def read_report(folder):
    """What the build knows about the size, the stack and the longest wait of a program."""
    report, _ = run_command([VES, "report", folder])

    return {
        name: int(re.search(pattern, report).group(1))
        for name, pattern in REPORT_NUMBERS.items()
    }


def run_program(folder):
    """Runs the only file of a project that may run."""
    programs = [path for path in folder.rglob("*") if path.is_file() and os.access(path, os.X_OK)]
    output, _ = run_command([programs[0]])

    return output


def record_program(source, work_folder):
    """What the build said about one program, and what a corrected one did."""
    folder = work_folder / source.stem
    write_project(source, folder)

    message, code = run_command([VES, "build", folder])
    is_built = code == 0
    assert is_built == (source.stem in CORRECT_PROGRAMS), f"{source}: {message}"

    lines = [line for line in message.split("\n") if line and not SOURCE_ECHO.match(line)]
    record = {"says": lines, "code": code}

    if source.stem == "instructions":
        record["machine"] = read_machine_code(folder / "build" / "program", "rbit", "b.n")

    if source.stem == "fix" and "deadline" in source.read_text():
        record["report"] = read_report(folder)

    if source.stem == "fix" and "Linux::exit" in source.read_text():
        record["output"] = run_program(folder)

    return record
