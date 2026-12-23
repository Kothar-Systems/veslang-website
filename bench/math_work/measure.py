#!/usr/bin/env python3
"""Counts the instructions of each f32 function on an emulated Cortex-M4 and fills math.json.

usage: VES=/path/to/ves python3 bench/math_work/measure.py EMPTY_FOLDER

Ves and newlib get the same 1,000 random inputs. The cost of the same loop without the function is
taken off.
"""

import json
import os
import pathlib
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

HERE = pathlib.Path(__file__).resolve().parent
VES = os.environ["VES"]
FEW, MANY = 100, 1100
ARM = ["arm-none-eabi-gcc", "-O2", "-mcpu=cortex-m4", "-mthumb"]
UNITS = {
    "GCC -O2, newlib, hardware float": ["-mfloat-abi=hard", "-mfpu=fpv4-sp-d16"],
    "GCC -O2, newlib, software float": ["-mfloat-abi=soft"],
}
LINK = ["--specs=rdimon.specs", "-Wl,-Ttext-segment=0x100000", "-lm"]
EMULATOR = ["qemu-arm", "-cpu", "cortex-m4", "-one-insn-per-tb", "-d", "nochain,exec", "-D"]
BUILD = """build: Project = Project {
    entry = "src/main.ves",
    target = LinuxThumb,
    proof = Errors,
}
"""
SMALL, ONE, TEN, KILO = "0x3A800000", "0x3F800000", "0x41200000", "0x44800000"
E_TOP, TWO_TOP, TEN_TOP = "0x42B00000", "0x42F00000", "0x42180000"
E_RULE, ARC, OVER_NOTHING = "x <= 88.72283", "x >= -1.0 and x <= 1.0", "x > 0.0"
SUM = "x >= -89.415985 and x <= 89.415985"
ANY = "x <= 1.0 or x > 1.0"
# The name in Ves, the largest input, whether it takes both signs, and its rule.
FUNCTIONS = {
    "exponential": (E_TOP, True, E_RULE),
    "exponential_two": (TWO_TOP, True, "x < 128.0"),
    "exponential_ten": (TEN_TOP, True, "x <= 38.531837"),
    "exponential_less_one": (E_TOP, True, E_RULE),
    "logarithm": (KILO, False, OVER_NOTHING),
    "logarithm_two": (KILO, False, OVER_NOTHING),
    "logarithm_ten": (KILO, False, OVER_NOTHING),
    "logarithm_plus_one": (KILO, False, "x > -1.0"),
    "sine": (TEN, True, ANY),
    "cosine": (TEN, True, ANY),
    "tangent": (TEN, True, ANY),
    "arc_sine": (ONE, True, ARC),
    "arc_cosine": (ONE, True, ARC),
    "arc_tangent": (KILO, True, ANY),
    "square_root": (KILO, False, "x >= 0.0"),
    "inverse_square_root": (KILO, False, OVER_NOTHING),
    "sine_of_half_turns": (TEN, True, ANY),
    "cosine_of_half_turns": (TEN, True, ANY),
    "cube_root": (KILO, True, ANY),
    "hyperbolic_sine": (E_TOP, True, SUM),
    "hyperbolic_cosine": (E_TOP, True, SUM),
    "hyperbolic_tangent": (TEN, True, ANY),
}


def run(command):
    done = subprocess.run([str(x) for x in command], capture_output=True, text=True)
    if done.returncode:
        sys.exit(f"{command[0]}: {(done.stdout + done.stderr)[:1500]}")
    return done.stdout


def spent(program):
    note = program.with_suffix(".trace")
    run([*EMULATOR, note, program])
    with open(note) as lines:
        count = sum(1 for line in lines if line.startswith("Trace"))
    note.unlink()
    return count


def mean(build):
    """The mean instructions of a call, without those of the loop."""
    of_loop, of_all = (spent(build(MANY, on)) - spent(build(FEW, on)) for on in (False, True))
    return round((of_all - of_loop) / (MANY - FEW), 2)


def ves(folder, name):
    high, both, rule = FUNCTIONS[name]

    def build(count, called):
        place = folder / f"ves-{name}-{count}-{called}"
        (place / "src").mkdir(parents=True)
        (place / "build.ves").write_text(BUILD)
        text = (HERE / "main.ves").read_text()
        for mark, value in {
            "LOW": SMALL, "HIGH": high, "SIGNS": "0x80000000" if both else "0",
            "COUNT": str(count), "RULE": rule, "CALL": f"Float32::{name}(x)" if called else "x",
        }.items():
            text = text.replace(mark, value)
        (place / "src" / "main.ves").write_text(text)
        run([VES, "build", place])
        return place / "build" / "program"

    return mean(build)


def newlib(folder, name, call, mode):
    high, both, _ = FUNCTIONS[name]

    def build(count, called):
        out = folder / f"c-{name}-{'hard' in mode}-{count}-{called}"
        given = [f"-DLOW={SMALL}u", f"-DHIGH={high}u", f"-DSIGNS={int(both)}", f"-DCOUNT={count}"]
        body = call.replace("sqrtf", "sqrtf(x)") if call.startswith("1/") else f"{call}(x)"
        given.append(f"-DCALL={body.replace('1/', '1.0f / ') if called else 'x'}")
        run([*ARM, *UNITS[mode], *given, HERE / "main.c", *LINK, "-o", out])
        return out

    return mean(build)


def main():
    folder = pathlib.Path(sys.argv[1])
    folder.mkdir(parents=True)
    page = HERE.parent / "math.json"
    rows = json.loads(page.read_text())

    def count(row):
        name = row["job"].removesuffix("-f32").replace("-", "_")
        if row["language"] == "Ves":
            return ves(folder, name)
        return newlib(folder, name, row["call"], row["mode"])

    counted = [row for row in rows if "instructions" in row]
    with ThreadPoolExecutor(2) as pool:
        for row, found in zip(counted, pool.map(count, counted)):
            print(f"{row['job']:28}{row['mode'][-14:]:16}{row['instructions']:9}{found:9}")
            row["instructions"] = found
    page.write_text(json.dumps(rows, indent=1) + "\n")


if __name__ == "__main__":
    main()
