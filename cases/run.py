#!/usr/bin/env python3
"""Builds and runs every case and writes what the tools said to cases/said.json.

VES names the compiler: VES=/path/to/ves python3 cases/run.py [case ...]
"""

import json
import os
import pathlib
import re
import shutil
import signal
import subprocess
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
VES = os.environ.get("VES", "ves")
WARN = ["-Wall", "-Wextra", "-Wconversion"]
ARM = ["-mcpu=cortex-m4", "-mthumb", "-c"]
CRASHES = (-signal.SIGSEGV, -signal.SIGABRT)
BUILD = """build: Project = Project {
    entry = "src/main.ves",
    target = LinuxX86_64,
    image = Image { format = ELF },
    proof = Errors,
    faults = Restart { limit = 0, within = 1s, then = Exit },
}
"""


def run(command, seconds=30, where=None):
    """Gives the output and the exit code, or None as the code when time ran out."""
    try:
        done = subprocess.run(
            command,
            cwd=where,
            capture_output=True,
            text=True,
            timeout=seconds,
            stdin=subprocess.DEVNULL,
        )
        return (done.stdout + done.stderr).strip(), done.returncode
    except subprocess.TimeoutExpired as late:
        return (late.stdout or b"").decode().strip(), None


def compiler(source, program):
    level = "-O0" if source.parent.name == "boeing787" else "-O2"
    board = "usart.h" in source.read_text()
    return {
        ".c": ["arm-none-eabi-gcc", *ARM, level, *WARN] if board else ["gcc", level, *WARN],
        ".cpp": ["g++", "-std=c++20", level, *WARN],
        ".rs": ["rustc", "--edition", "2024", "-C", "opt-level=2"],
        ".adb": ["gnatmake", "-q", "-gnat2022", "-gnatwa", level],
    }[source.suffix] + ["-o", program, source]


def verdict(built, warnings, code, output):
    if not built:
        return "Won't build"
    if "light off" in output:
        return "Cleans up"
    if "ready: yes" in output:
        return "Gets it right"
    if code in CRASHES or "Storage_Error" in output or "stack overflow" in output:
        return "Crashes"
    if code not in (0, None):
        return "Stops as it runs"
    return "Warns" if warnings else "Builds"


def other(source, work):
    """One program in C, C++, Rust or Ada: what its compiler said and what it did."""
    program = work / f"bug{source.suffix[1:]}"
    command = compiler(source, program)
    chip = source.parent.name == "chip" and source.suffix == ".cpp"
    says, code = run([*command[:-3], "-c", *command[-3:]] if chip else command, where=work)
    if code != 0:
        return {"warnings": says, "verdict": "Won't build"}
    if chip or "-c" in command:
        return {"warnings": says, "verdict": verdict(True, says, 0, "")}
    late = 5 if source.parent.name == "kettle" else 30
    output, code = run(["stdbuf", "-oL", program], late)
    result = {"warnings": says, "output": output, "code": code}
    result["verdict"] = verdict(True, says, code, output)
    if code == -signal.SIGSEGV:
        result["output"] = "Segmentation fault"
    return result


def ves(source, work):
    folder = work / source.stem
    (folder / "src").mkdir(parents=True)
    own = source.parent / "build.ves"
    (folder / "build.ves").write_text(own.read_text() if own.exists() else BUILD)
    shutil.copy(source, folder / "src" / "main.ves")
    says, code = run([VES, "check", folder])
    echo = re.compile(r"\s|help:|\d+ functions of")
    lines = [line for line in says.split("\n") if line and not echo.match(line)]
    assert (code == 0) == (source.stem == "fix"), f"{source}: {says}"
    result = {"says": lines, "code": code}
    if source.stem == "fix" and "Linux::exit" in source.read_text():
        run([VES, "build", folder])
        built = [f for f in folder.rglob("*") if f.is_file() and os.access(f, os.X_OK)]
        result["output"] = run([built[0]])[0]
    return result


def main():
    store = HERE / "said.json"
    said = json.loads(store.read_text()) if store.exists() else {}
    chosen = sys.argv[1:] or sorted(p.name for p in HERE.iterdir() if p.is_dir())
    for name in chosen:
        case = HERE / name
        with tempfile.TemporaryDirectory() as temporary:
            work = pathlib.Path(temporary)
            found = {}
            for source in sorted(case.iterdir()):
                if source.suffix in (".c", ".cpp", ".rs", ".adb"):
                    found[source.suffix[1:]] = other(source, work)
                if source.suffix == ".ves" and source.name != "build.ves":
                    found[source.stem] = ves(source, work)
        found["bug"] = found["c"] if "c" in found else found["adb"]
        said[name] = found
    store.write_text(json.dumps(said, indent=1, sort_keys=True) + "\n")
    for name in chosen:
        row = [said[name].get(kind, {}).get("verdict", "") for kind in ("c", "cpp", "rs", "adb")]
        print(f"{name:12}", " | ".join(f"{one:16}" for one in row))


if __name__ == "__main__":
    main()
