#!/usr/bin/env python3
"""Builds the version 6 jobs, checks their answers and counts the work of one round.

usage: VES=/path/to/ves STEP=/path/to/step python3 bench/version6.py WORK [job ...]

A job runs as many rounds as it has arguments, its own name included. Each platform is compared with
the results of run.py for the same instruction set.
"""

import json
import os
import pathlib
import subprocess
import sys

import expect
from run import size

HERE = pathlib.Path(__file__).resolve().parent
VES = os.environ["VES"]
STEP = os.environ["STEP"]
TRACE = ["-one-insn-per-tb", "-d", "nochain,exec", "-D"]
PLATFORMS = {
    "x86-64": ("LinuxX86_64", None),
    "rv64": ("LinuxRISCV64", "qemu-riscv64"),
    "sifive": ("LinuxRISCV32", "qemu-riscv32"),
    "stm32f405": ("LinuxThumb", "qemu-arm"),
    "raspi4": ("LinuxArm64", "qemu-aarch64"),
}
BUILD = """build: Project = Project {
    entry = "src/main.ves",
    target = %s,
    proof = Errors,
}
"""


def spend(program, machine, rounds, note):
    """Gives the answer and the number of instructions of a run."""
    given = [str(n) for n in range(2, rounds + 1)]
    if machine is None:
        done = subprocess.run([STEP, program, *given], capture_output=True, text=True, timeout=120)
        return done.stdout.strip(), int(done.stderr)
    command = [machine, *TRACE, note, program, *given]
    done = subprocess.run(command, capture_output=True, text=True, timeout=120)
    with open(note) as lines:
        count = sum(1 for line in lines if line.startswith("Trace"))
    os.remove(note)
    return done.stdout.strip(), count


def measure(work, platform, job):
    target, machine = PLATFORMS[platform]
    folder = work / f"{platform}-{job}"
    (folder / "src").mkdir(parents=True, exist_ok=True)
    (folder / "src" / "main.ves").write_text((HERE / "start" / "six.ves").read_text())
    (folder / "src" / "job.ves").write_text((HERE / job / "six.ves").read_text())
    (folder / "build.ves").write_text(BUILD % target)
    made = subprocess.run([VES, "build", folder], capture_output=True, text=True)
    program = folder / "build" / "program"
    if made.returncode:
        return None, (made.stdout + made.stderr).strip().split("\n")[0]
    spent = []
    for rounds in (1, 3):
        said, count = spend(program, machine, rounds, folder / "trace")
        wanted = f"{getattr(expect, job)(rounds):08X}"
        if said != wanted:
            return None, f"{rounds} rounds gave {said!r}, wanted {wanted}"
        spent.append(count)
    row = dict(job=job, platform=platform, language="Ves", mode="version 6", bytes=size(program))
    row["instructions"] = round((spent[1] - spent[0]) / 2)
    return row, ""


def main():
    work = pathlib.Path(sys.argv[1])
    jobs = sys.argv[2:] or [job.__name__ for job in expect.ALL]
    held = json.loads((HERE / "results.json").read_text())
    gcc = {
        (r["job"], r["platform"]): r["instructions"]
        for r in held
        if r["mode"] == "GCC -O2" and r["language"] == "C" and "instructions" in r
    }
    rows = []
    for platform in PLATFORMS:
        shares = []
        for job in jobs:
            row, fault = measure(work, platform, job)
            if not row:
                print(platform, job, fault)
                continue
            rows.append(row)
            shares.append(row["instructions"] / gcc[job, platform])
            print(platform, job, row["instructions"], f"{shares[-1]:.2f}", row["bytes"], flush=True)
        if shares:
            middle = 1.0
            for share in shares:
                middle *= share ** (1 / len(shares))
            print(f"{platform}: {len(shares)} right, {middle:.2f} times GCC -O2")
    store = HERE / os.environ.get("OUT", "version6.json")
    new = {(row["job"], row["platform"]) for row in rows}
    if store.exists():
        old = json.loads(store.read_text())
        rows += [row for row in old if (row["job"], row["platform"]) not in new]
    rows.sort(key=lambda row: (row["job"], row["platform"]))
    store.write_text(json.dumps(rows, indent=0) + "\n")


if __name__ == "__main__":
    main()
