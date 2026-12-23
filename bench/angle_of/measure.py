#!/usr/bin/env python3
"""Judges angle_of and atan2f with MPFR, counts their instructions and writes angle_of.json.

usage: VES=/path/to/ves python3 bench/angle_of/measure.py EMPTY_FOLDER

The same million pairs go to Ves and glibc on x86-64, and to Ves and newlib on an emulated
Cortex-M4. The cost of the loop around the call is taken off.
"""

import json
import os
import pathlib
import subprocess
import sys

HERE = pathlib.Path(__file__).resolve().parent
VES = os.environ["VES"]
FEW, MANY, ALL = 20, 1020, 1_000_000
UNIT = ["-mfloat-abi=hard", "-mfpu=fpv4-sp-d16"]
ARM = ["arm-none-eabi-gcc", "-O2", "-mcpu=cortex-m4", "-mthumb"]
LINK = ["--specs=rdimon.specs", "-Wl,-Ttext-segment=0x100000", "-lm"]
EMULATOR = ["qemu-arm", "-cpu", "cortex-m4"]
BUILD = """build: Project = Project {
    entry = "src/main.ves",
    target = %s,
    proof = Errors,
}
"""


def run(command, given=None):
    done = subprocess.run([str(x) for x in command], input=given, capture_output=True, text=True)
    if done.returncode:
        sys.exit(f"{command[0]}: {(done.stdout + done.stderr)[:1500]}")
    return done.stdout


def build_ves(folder, target, calls, count, shown):
    place = folder / f"ves-{target}-{calls}-{count}-{shown}"
    (place / "src").mkdir(parents=True)
    (place / "build.ves").write_text(BUILD % target)
    call = "angle_bits(up, across)" if calls else "bits(up, u32) ^ bits(across, u32)"
    text = (HERE / "six.ves").read_text().replace("COUNT", str(count)).replace("CALL", call)
    (place / "src" / "main.ves").write_text(text.replace("SHOWN", str(shown).lower()))
    run([VES, "build", place])
    return place / "build" / "program"


def build_c(folder, flags, calls, count, shown):
    out = folder / f"c-{len(flags)}-{calls}-{count}-{shown}"
    given = [f"-DCOUNT={count}", f"-DCALLS={int(calls)}", *(["-DSHOW"] if shown else [])]
    run([*ARM, *flags, *given, HERE / "main.c", *LINK, "-o", out])
    return out


def spent(program, folder):
    note = folder / "trace"
    run([*EMULATOR, "-one-insn-per-tb", "-d", "nochain,exec", "-D", note, program])
    with open(note) as lines:
        count = sum(1 for line in lines if line.startswith("Trace"))
    note.unlink()
    return count


def cost(folder, build, kind):
    """The mean instructions of one call, without those of the loop."""
    of_loop, of_all = (
        spent(build(folder, kind, calls, MANY, False), folder)
        - spent(build(folder, kind, calls, FEW, False), folder)
        for calls in (False, True)
    )
    return round((of_all - of_loop) / (MANY - FEW))


def main():
    folder = pathlib.Path(sys.argv[1])
    folder.mkdir(parents=True)
    judge = folder / "judge"
    run(["gcc", "-O2", HERE / "judge.c", "-lmpfr", "-lm", "-o", judge])
    answers = {
        "Ves, x86-64": run([build_ves(folder, "LinuxX86_64", True, ALL, True)]),
        "Ves, Cortex-M4": run([*EMULATOR, build_ves(folder, "LinuxThumb", True, ALL, True)]),
        "C, newlib": run([*EMULATOR, build_c(folder, UNIT, True, ALL, True)]),
    }
    found = {"pairs": ALL, "missed": {}, "instructions": {}}
    for name, given in answers.items():
        lines, wrong, wrong_here = map(int, run([judge], given).split())
        if lines != ALL:
            sys.exit(f"{name} gave {lines} answers")
        found["missed"][name] = wrong
        found["missed"]["C, glibc"] = wrong_here
    found["instructions"] = {
        "Ves": cost(folder, build_ves, "LinuxThumb"),
        "C, float unit": cost(folder, build_c, UNIT),
        "C, no float unit": cost(folder, build_c, []),
    }
    print(found)
    (HERE.parent / "angle_of.json").write_text(json.dumps(found, indent=1) + "\n")


if __name__ == "__main__":
    main()
