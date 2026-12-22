#!/usr/bin/env python3
"""Tries every Ves listing of the guide on a compiler and writes guide/today.json.

usage: VES=/path/to/ves python3 tools/today.py

A listing is tried for Linux and for the board of cases/chip/build.ves, alone and then with the
listings above it in the same chapter.
"""

import hashlib
import json
import os
import pathlib
import re
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "cases"))

from run import BUILD, VES  # noqa: E402

BOARD = (ROOT / "cases" / "chip" / "build.ves").read_text()


def check(source, build):
    with tempfile.TemporaryDirectory() as temporary:
        folder = pathlib.Path(temporary)
        (folder / "src").mkdir()
        (folder / "build.ves").write_text(build)
        (folder / "src" / "main.ves").write_text(source + "\n")
        done = subprocess.run(
            [VES, "build", folder], capture_output=True, text=True, stdin=subprocess.DEVNULL
        )
    said = done.stdout + done.stderr
    codes = re.findall(r"error\[(V\d+)\]: ([^\n]*)\nat src/main\.ves:(\d+)", said)
    return done.returncode, codes, said


def project(name):
    """Builds a program of several files for the board and for Linux, and keeps what it prints."""
    parts = ROOT / "programs" / name
    for main, build in (("board.ves", BOARD), ("test.ves", BUILD)):
        with tempfile.TemporaryDirectory() as temporary:
            folder = pathlib.Path(temporary)
            (folder / "src").mkdir()
            (folder / "build.ves").write_text(build)
            for file in parts.glob("*.ves"):
                if file.name not in ("board.ves", "test.ves"):
                    (folder / "src" / file.name).write_text(file.read_text())
            (folder / "src" / "main.ves").write_text((parts / main).read_text())
            done = subprocess.run([VES, "build", folder], capture_output=True, text=True)
            if done.returncode:
                return "not yet", (done.stdout + done.stderr).split("\n")[0]
            if main == "test.ves":
                ran = subprocess.run([folder / "build" / "program"], capture_output=True, text=True)
                (parts / "output.txt").write_text(ran.stdout + ran.stderr)
    return "builds", ""


def judge(source, above, stop, level):
    """Gives builds, stops, gap or not yet, with the first thing the compiler said."""
    first = ""
    for text in (source, "\n\n".join([*above, source])):
        shift = len(text.split("\n")) - len(source.split("\n"))
        for build in (BUILD, BOARD):
            build = build.replace("proof = Errors", f"proof = {level}")
            code, codes, said = check(text, build)
            if stop:
                want, line = stop.split(":")
                if (want, int(line) + shift) in [(c, int(at)) for c, _, at in codes]:
                    others = [c for c, _, _ in codes if c != want]
                    if not others:
                        return "stops", ""
                if code == 0:
                    first = "it builds"
            elif code == 0:
                return "builds", ""
            if codes and not first:
                first = " ".join(codes[0][:2])
    return "gap" if first == "it builds" else "not yet", first


def main():
    found = {}
    for path in sorted((ROOT / "guide").glob("*.md")):
        above = []
        for match in re.finditer(r"^```ves([^\n]*)\n(.*?)^```$", path.read_text(), re.S | re.M):
            options, source = match.group(1), match.group(2).rstrip("\n")
            named = re.search(r"file=(\S+)", options)
            if named:
                place = named.group(1)
                source = (ROOT / place if "/" in place else ROOT / "programs" / place).read_text()
                source = source.rstrip("\n")
            if not source.strip():
                continue
            if "title=build.ves" in options:
                sample = "hex.ves" if "LinuxX86_64" in source else "blinky.ves"
                code, codes, _ = check((ROOT / "programs" / sample).read_text(), source)
                key = hashlib.sha1(source.encode()).hexdigest()[:12]
                found[key] = {
                    "chapter": path.stem,
                    "verdict": "not yet" if code else "builds",
                    "first": " ".join(codes[0][:2]) if codes else "",
                }
                continue
            many = re.search(r"project=(\w+)", options)
            if many:
                verdict, first = project(many.group(1))
                key = hashlib.sha1(source.encode()).hexdigest()[:12]
                found[key] = {"chapter": path.stem, "verdict": verdict, "first": first}
                continue
            stop = re.search(r"stop=(V\d+:\d+)", options)
            level = re.search(r"level=(\w+)", options)
            verdict, first = judge(
                source, above, stop and stop.group(1), level.group(1) if level else "Errors"
            )
            key = hashlib.sha1(source.encode()).hexdigest()[:12]
            found[key] = {"chapter": path.stem, "verdict": verdict, "first": first}
            if not stop and source not in above:
                above.append(source)
    (ROOT / "guide" / "today.json").write_text(json.dumps(found, indent=1) + "\n")
    counts = {}
    for one in found.values():
        counts[one["verdict"]] = counts.get(one["verdict"], 0) + 1
        if one["verdict"] != "builds" and one["verdict"] != "stops":
            print(f'{one["chapter"]:16} {one["verdict"]:8} {one["first"][:100]}')
    print(counts)


if __name__ == "__main__":
    main()
