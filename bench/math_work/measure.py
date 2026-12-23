#!/usr/bin/env python3
"""Counts the instructions of the f32 functions in Ves and in newlib."""

import argparse
import functools
import json
import pathlib
import sys
from concurrent.futures import ThreadPoolExecutor

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))

from commands import run_command  # noqa: E402
from project_folders import build_project, write_project  # noqa: E402
from tracing import count_instructions  # noqa: E402

FEW, MANY = 100, 1100
C_COMPILER = ["arm-none-eabi-gcc", "-O2", "-mcpu=cortex-m4", "-mthumb"]

FLOAT_FLAGS = {
    "GCC -O2, newlib, hardware float": ["-mfloat-abi=hard", "-mfpu=fpv4-sp-d16"],
    "GCC -O2, newlib, software float": ["-mfloat-abi=soft"],
}

LINK_FLAGS = ["--specs=rdimon.specs", "-Wl,-Ttext-segment=0x100000", "-lm"]

# The inputs as the bits of an f32.
SMALLEST, ONE, TEN, KILO = "0x3A800000", "0x3F800000", "0x41200000", "0x44800000"
TOP_OF_E, TOP_OF_TWO, TOP_OF_TEN = "0x42B00000", "0x42F00000", "0x42180000"

E_RULE = "x <= 88.72283"
ARC_RULE = "x >= -1.0 and x <= 1.0"
POSITIVE = "x > 0.0"
HYPERBOLIC_RULE = "x >= -89.415985 and x <= 89.415985"
ANY = "x <= 1.0 or x > 1.0"

# The name in Ves, the largest input, whether it takes both signs, and its rule.
FUNCTIONS = {
    "exponential": (TOP_OF_E, True, E_RULE),
    "exponential_two": (TOP_OF_TWO, True, "x < 128.0"),
    "exponential_ten": (TOP_OF_TEN, True, "x <= 38.531837"),
    "exponential_less_one": (TOP_OF_E, True, E_RULE),
    "logarithm": (KILO, False, POSITIVE),
    "logarithm_two": (KILO, False, POSITIVE),
    "logarithm_ten": (KILO, False, POSITIVE),
    "logarithm_plus_one": (KILO, False, "x > -1.0"),
    "sine": (TEN, True, ANY),
    "cosine": (TEN, True, ANY),
    "tangent": (TEN, True, ANY),
    "arc_sine": (ONE, True, ARC_RULE),
    "arc_cosine": (ONE, True, ARC_RULE),
    "arc_tangent": (KILO, True, ANY),
    "square_root": (KILO, False, "x >= 0.0"),
    "inverse_square_root": (KILO, False, POSITIVE),
    "sine_of_half_turns": (TEN, True, ANY),
    "cosine_of_half_turns": (TEN, True, ANY),
    "cube_root": (KILO, True, ANY),
    "hyperbolic_sine": (TOP_OF_E, True, HYPERBOLIC_RULE),
    "hyperbolic_cosine": (TOP_OF_E, True, HYPERBOLIC_RULE),
    "hyperbolic_tangent": (TEN, True, ANY),
}


def build_ves(folder, name, count, is_called):
    largest, has_both_signs, rule = FUNCTIONS[name]
    text = (HERE / "main.ves").read_text()
    marks = {
        "LOW": SMALLEST,
        "HIGH": largest,
        "SIGNS": "0x80000000" if has_both_signs else "0",
        "COUNT": str(count),
        "RULE": rule,
        "CALL": f"Float32::{name}(x)" if is_called else "x",
    }

    for mark, code in marks.items():
        text = text.replace(mark, code)

    project_folder = folder / f"ves-{name}-{count}-{is_called}"
    write_project(project_folder, "LinuxThumb", {"main.ves": text})

    return build_project(project_folder)


def make_c_call(call):
    """The code of a call in C. A call such as 1/sqrtf stands for one divided by it."""

    if call.startswith("1/"):
        return call.replace("sqrtf", "sqrtf(x)").replace("1/", "1.0f / ")

    return f"{call}(x)"


def build_newlib(folder, name, call, mode, count, is_called):
    largest, has_both_signs, _ = FUNCTIONS[name]
    program = folder / f"c-{name}-{'hard' in mode}-{count}-{is_called}"
    defines = [
        f"-DLOW={SMALLEST}u",
        f"-DHIGH={largest}u",
        f"-DSIGNS={int(has_both_signs)}",
        f"-DCOUNT={count}",
        f"-DCALL={make_c_call(call) if is_called else 'x'}",
    ]

    command = [
        *C_COMPILER, *FLOAT_FLAGS[mode], *defines, HERE / "main.c", *LINK_FLAGS, "-o", program,
    ]

    run_command(command)

    return program


def count_loop(build, is_called):
    """The instructions that a program takes for its last 1,000 rounds."""
    many, few = (build(count, is_called) for count in (MANY, FEW))

    return (
        count_instructions(many, many.with_suffix(".trace"))
        - count_instructions(few, few.with_suffix(".trace"))
    )


def count_call(build):
    """The mean instructions of a call, without those of the loop."""
    empty_loop = count_loop(build, False)
    full_loop = count_loop(build, True)

    return round((full_loop - empty_loop) / (MANY - FEW), 2)


def count_row(folder, row):
    name = row["job"].removesuffix("-f32").replace("-", "_")

    if row["language"] == "Ves":
        return count_call(functools.partial(build_ves, folder, name))

    return count_call(functools.partial(build_newlib, folder, name, row["call"], row["mode"]))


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
    results = HERE.parent / "math.json"
    rows = json.loads(results.read_text())
    counted_rows = [row for row in rows if "instructions" in row]

    with ThreadPoolExecutor(2) as pool:
        counts = pool.map(functools.partial(count_row, folder), counted_rows)

        for row, count in zip(counted_rows, counts):
            print(f"{row['job']:28}{row['mode'][-14:]:16}{row['instructions']:9}{count:9}")
            row["instructions"] = count

    results.write_text(json.dumps(rows, indent=1) + "\n")


if __name__ == "__main__":
    main()
