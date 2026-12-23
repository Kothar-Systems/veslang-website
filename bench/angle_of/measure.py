#!/usr/bin/env python3
"""Judges the answers of angle_of in Ves and in C, and counts its instructions."""

import argparse
import json
import pathlib
import sys

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))

from commands import run_command  # noqa: E402
from project_folders import build_project, write_project  # noqa: E402
from tracing import EMULATOR, count_instructions  # noqa: E402

FEW, MANY, ALL = 20, 1020, 1_000_000
FLOAT_UNIT = ["-mfloat-abi=hard", "-mfpu=fpv4-sp-d16"]
C_COMPILER = ["arm-none-eabi-gcc", "-O2", "-mcpu=cortex-m4", "-mthumb"]
LINK_FLAGS = ["--specs=rdimon.specs", "-Wl,-Ttext-segment=0x100000", "-lm"]


def build_ves(folder, target, is_called, count, is_shown):
    call = "angle_bits(up, across)" if is_called else "bits(up, u32) ^ bits(across, u32)"
    text = (HERE / "six.ves").read_text()
    text = text.replace("COUNT", str(count)).replace("CALL", call)
    text = text.replace("SHOWN", str(is_shown).lower())

    project_folder = folder / f"ves-{target}-{is_called}-{count}-{is_shown}"
    write_project(project_folder, target, {"main.ves": text})

    return build_project(project_folder)


def build_c(folder, flags, is_called, count, is_shown):
    program = folder / f"c-{len(flags)}-{is_called}-{count}-{is_shown}"
    defines = [
        f"-DCOUNT={count}", f"-DCALLS={int(is_called)}", *(["-DSHOW"] if is_shown else []),
    ]

    command = [
        *C_COMPILER, *flags, *defines, HERE / "main.c", *LINK_FLAGS, "-o", program,
    ]

    run_command(command)

    return program


def count_loop(folder, build, target, is_called):
    """The instructions that a program takes for its last 1,000 rounds."""
    many, few = (
        count_instructions(build(folder, target, is_called, count, False), folder / "trace")
        for count in (MANY, FEW)
    )

    return many - few


def count_call(folder, build, target):
    """The mean instructions of one call, without those of the loop."""
    empty_loop = count_loop(folder, build, target, False)
    full_loop = count_loop(folder, build, target, True)

    return round((full_loop - empty_loop) / (MANY - FEW))


def run_answers(folder):
    """What each program prints for all pairs of numbers."""
    host_program = build_ves(folder, "LinuxX86_64", True, ALL, True)
    arm_program = build_ves(folder, "LinuxThumb", True, ALL, True)
    c_program = build_c(folder, FLOAT_UNIT, True, ALL, True)

    return {
        "Ves, x86-64": run_command([host_program]),
        "Ves, Cortex-M4": run_command([*EMULATOR, arm_program]),
        "C, newlib": run_command([*EMULATOR, c_program]),
    }


def count_missed(folder, answers):
    """How many answers of each program differ from the nearest f32, and how many of glibc do."""
    judge = folder / "judge"
    run_command(["gcc", "-O2", HERE / "judge.c", "-lmpfr", "-lm", "-o", judge])
    missed = {}

    for name, text in answers.items():
        line_count, wrong_count, glibc_wrong_count = map(int, run_command([judge], text).split())

        if line_count != ALL:
            sys.exit(f"{name} gave {line_count} answers")

        missed[name] = wrong_count
        missed["C, glibc"] = glibc_wrong_count

    return missed


def read_arguments():
    parser = argparse.ArgumentParser(
        description=__doc__,
        epilog="VES names the compiler.",
    )

    parser.add_argument("folder", type=pathlib.Path, help="folder to make for the programs")

    return parser.parse_args()


def main():
    folder = read_arguments().folder
    folder.mkdir(parents=True)

    results = {
        "pairs": ALL,
        "missed": count_missed(folder, run_answers(folder)),
        "instructions": {
            "Ves": count_call(folder, build_ves, "LinuxThumb"),
            "C, float unit": count_call(folder, build_c, FLOAT_UNIT),
            "C, no float unit": count_call(folder, build_c, []),
        },
    }

    print(results)
    (HERE.parent / "angle_of.json").write_text(json.dumps(results, indent=1) + "\n")


if __name__ == "__main__":
    main()
