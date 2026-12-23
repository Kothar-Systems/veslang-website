#!/usr/bin/env python3
"""VES=ves python3 tools/today.py builds each listing of the guide and writes today.json."""

import hashlib
import json
import os
import pathlib
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "cases"))

from run import BUILD, VES  # noqa: E402

NOINIT = "noinit: Region = Region { start = 0x2001_BC00, size = 1KiB }"
BOARD = (
    (ROOT / "cases" / "chip" / "build.ves")
    .read_text()
    .replace("size = 112KiB }", f"size = 111KiB }}\n{NOINIT}")
    .replace("[flash, sram]", "[flash, sram, noinit]")
)


IDLE = "reactor Idle {\n    var n: u8 = 0\n\n    on every 1s {\n        n = n +% 1\n    }\n}"


def file_of(source):
    """Gives the file under src that a listing belongs in."""
    module = re.search(r"^module ([\w:]+)", source, re.M)

    if not module:
        return "main.ves"

    parts = module.group(1).split("::")

    return "/".join(re.sub(r"(?<=[a-z0-9])(?=[A-Z])", "_", word).lower() for word in parts) + ".ves"


def add_archives(folder, sources):
    """Packs programs/NAME.c into the archive libNAME.a that a listing asks for."""

    for name in set(re.findall(r'^extern c "lib(\w+)\.a"', "\n".join(sources), re.M)):
        code = ROOT / "programs" / f"{name}.c"

        if code.exists():
            part = folder / f"{name}.o"
            subprocess.run(["gcc", "-O2", "-c", code, "-o", part], check=True)
            subprocess.run(["ar", "rcs", folder / f"lib{name}.a", part], check=True)


def check(sources, build):
    """Builds the listings as one project and gives each error with its file and line."""
    files = {}

    for source in sources:
        files.setdefault(file_of(source), []).append(source)

    files.setdefault("main.ves", [IDLE])

    with tempfile.TemporaryDirectory() as temporary:
        folder = pathlib.Path(temporary)
        (folder / "build.ves").write_text(build)
        add_archives(folder, sources)

        for name, texts in files.items():
            (folder / "src" / name).parent.mkdir(parents=True, exist_ok=True)
            (folder / "src" / name).write_text("\n\n".join(texts) + "\n")

        done = subprocess.run(
            [VES, "build", folder], capture_output=True, text=True, stdin=subprocess.DEVNULL
        )

    said = done.stdout + done.stderr
    codes = re.findall(r"error\[(V\d+)\]: ([^\n]*)\nat ([\w/.]+):(\d+)", said)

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


def words(said, code, shift):
    """The message with this code, without the lines of source, counted from the listing's top."""
    part = said[said.index(f"error[{code}]"):].split("\nerror[")[0]
    lines = [
        text_line for text_line in part.split("\n")
        if text_line.strip() and not re.match(r" |at [\w/.]+:\d+$", text_line)
    ]
    lines = [text_line for text_line in lines if not re.match(r"\d+ functions of", text_line)]

    def moved(found):
        line = int(found.group(1))

        return f"on line {line - shift}" if line > shift else found.group()

    return [re.sub(r"on line (\d+)(?! of)", moved, text_line) for text_line in lines]


def attempt(sources, stop, settings):
    """Builds the last listing with those before it, and gives a verdict and the message."""
    first = ""
    home = file_of(sources[-1])
    beside = [entry for entry in sources[:-1] if file_of(entry) == home]
    shift = sum(len(entry.split("\n")) + 1 for entry in beside)

    for build in (BUILD, BOARD):
        build = build.replace("proof = Errors", settings)
        code, codes, said = check(sources, build)

        if stop:
            want, line = stop.split(":")
            place = (want, f"src/{home}", str(int(line) + shift))

            if place in [(code, file, at) for code, _, file, at in codes]:
                others = [entry[0] for entry in codes if entry[0] != want]

                if not others:
                    return "stops", words(said, want, shift)

            if code == 0:
                first = "it builds"
        elif code == 0:
            return "builds", ""

        if codes and (not first or "FeatherF405" in build):
            first = "{} {} ({}:{})".format(*codes[0])

    return "", first


def name_of(listing, users):
    """The first name a listing declares that one of the users mentions."""
    names = re.findall(r"^(?:type |module |reactor )?([A-Za-z_][\w:]*)(?=[(:<\s])", listing, re.M)
    openers = ("use", "check", "type", "module", "reactor")
    names = [word.rstrip(":") for word in names if word not in openers]
    used = [word for word in names if any(re.search(rf"\b{word}\b", user) for user in users)]

    return (used or names)[0]


def judge(source, above, stop, settings):
    """Gives builds, stops, gap or not yet, the first message, and the listings it goes on from."""
    verdict, first = attempt([source], stop, settings)

    if verdict:
        return verdict, first, []

    verdict, later = attempt([*above, source], stop, settings)

    if not verdict:
        first = later or first

        return "gap" if first == "it builds" else "not yet", first, []

    needed = list(above)
    says = later

    for one in above:
        fewer = [listing_before for listing_before in needed if listing_before != one]

        if attempt([*fewer, source], stop, settings)[0]:
            needed = fewer
            says = attempt([*fewer, source], stop, settings)[1]

    names = [
        name_of(listing_before, [source, *needed[at + 1 :]])
        for at, listing_before in enumerate(needed)
    ]

    return verdict, says, names


def chapter(path):
    """Tries the listings of one chapter in their order."""
    found = {}
    above = []

    for match in re.finditer(r"^```ves([^\n]*)\n(.*?)^```$", path.read_text(), re.S | re.M):
        options, source = match.group(1), match.group(2).rstrip("\n")
        named = re.search(r"file=(\S+)", options)

        if named:
            place = named.group(1)
            source = (ROOT / place if "/" in place else ROOT / "programs" / place).read_text()
            source = source.rstrip("\n")

        if not source.strip() or " shown" in options:
            continue

        if "title=build.ves" in options:
            sample = "hex.ves" if "LinuxX86_64" in source else "blinky.ves"
            code, codes, _ = check([(ROOT / "programs" / sample).read_text()], source)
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
        settings = f"proof = {level.group(1) if level else 'Errors'}"
        unprotected = re.search(r"unprotected=(\w+)", options)

        if unprotected:
            settings += f",\n    unprotected = [{unprotected.group(1)}]"

        verdict, first, needs = judge(source, above, stop and stop.group(1), settings)
        key = hashlib.sha1(source.encode()).hexdigest()[:12]
        found[key] = {"chapter": path.stem, "verdict": verdict, "first": first}

        if verdict == "stops":
            found[key].update(first="", says=first)

        if needs:
            found[key]["needs"] = needs
            print(f"{path.stem:16} goes on from {', '.join(needs)}")

        if not stop and source not in above:
            above.append(source)

    return found


def main():
    found = {}

    with ThreadPoolExecutor(3) as pool:
        for part in pool.map(chapter, sorted((ROOT / "guide").glob("*.md"))):
            found.update(part)

    (ROOT / "guide" / "today.json").write_text(json.dumps(found, indent=1) + "\n")
    counts = {}

    for one in found.values():
        counts[one["verdict"]] = counts.get(one["verdict"], 0) + 1

        if one["verdict"] != "builds" and one["verdict"] != "stops":
            print(f'{one["chapter"]:16} {one["verdict"]:8} {one["first"][:100]}')

    print(counts)


if __name__ == "__main__":
    main()
