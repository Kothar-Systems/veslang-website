#!/usr/bin/env python3
"""Tries the sentences of the guide on a compiler: each has a program in guide/facts/*.txt.

usage: VES=/path/to/ves python3 tools/facts.py [CHAPTER...]

An entry starts with === and a sentence of the chapter, word for word. The line after it says what
the program has to do: builds, stops V0302, says WORDS, or prints WORDS. A program may give its own
proof level after a semicolon, and is tried for Linux and then for the board of cases/chip.
"""

import os
import pathlib
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))

from today import BOARD, BUILD, check  # noqa: E402

PRINTER = """

reactor Printer {
    owns out: Stdout = stdout

    on start {
        shown(out)
        Linux::exit(0)
    }
}"""


def entries(path):
    for part in re.split(r"^=== ", path.read_text(), flags=re.M)[1:]:
        said, wanted, program = part.split("\n", 2)
        wanted, level = re.match(r"(.*?)(?:; (Flow|Errors|Contracts|Timing))?$", wanted).groups()
        yield said, wanted, level or "Errors", program.strip("\n")


def printed(program):
    with tempfile.TemporaryDirectory() as folder:
        place = pathlib.Path(folder)
        (place / "src").mkdir()
        (place / "build.ves").write_text(BUILD)
        (place / "src" / "main.ves").write_text(program + PRINTER + "\n")
        done = subprocess.run([os.environ["VES"], "build", place], capture_output=True, text=True)
        if done.returncode:
            return (done.stdout + done.stderr).split("\n")[0]
        ran = subprocess.run([place / "build" / "program"], capture_output=True, text=True)
        return " / ".join((ran.stdout + ran.stderr).split("\n")).strip(" /")


def judge(one):
    chapter, said, wanted, level, program = one
    text = (ROOT / "guide" / f"{chapter}.md").read_text()
    if said not in text:
        return chapter, said, "is not in the chapter"
    if wanted.startswith("prints"):
        found = printed(program)
        return chapter, said, "" if found == wanted[7:] else f"wanted {wanted}, found {found}"
    found = []
    for build in (BUILD, BOARD):
        code, codes, _ = check([program], build.replace("proof = Errors", f"proof = {level}"))
        if code == 0:
            found.append("builds")
        else:
            found.append("stops " + (codes[0][0] if codes else "with no code"))
            found[-1] += "".join(f" ({codes[0][1]}, line {codes[0][3]})" for _ in codes[:1])
    ok = any(one == wanted or one.startswith(wanted + " ") for one in found)
    if wanted.startswith("says "):
        ok = any(wanted[5:] in one for one in found)
    return chapter, said, "" if ok else f"wanted {wanted}, found {' and '.join(found)}"


def main():
    jobs = []
    for path in sorted((ROOT / "guide" / "facts").glob("*.txt")):
        if not sys.argv[1:] or path.stem in sys.argv[1:]:
            jobs += [(path.stem, *one) for one in entries(path)]
    with ThreadPoolExecutor(3) as pool:
        answers = list(pool.map(judge, jobs))
    wrong = [one for one in answers if one[2]]
    for chapter, said, why in wrong:
        print(f"{chapter}: {said}\n    {why}")
    print(f"{len(answers) - len(wrong)} of {len(answers)} sentences hold")
    sys.exit(bool(wrong))


if __name__ == "__main__":
    main()
