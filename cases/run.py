#!/usr/bin/env python3
"""Builds and runs every case and writes what the tools said to cases/said.json.

VES names the compiler: VES=/path/to/ves python3 cases/run.py
"""

import json
import os
import pathlib
import re
import shutil
import subprocess
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
VES = os.environ.get("VES", "ves")
WARN = ["-Wall", "-Wextra", "-Wconversion"]
BUILD = """build: Project = Project {
    entry = "src/main.ves",
    target = LinuxX86_64,
    image = Image { format = %s },
    proof = Flow,
    faults = Restart { limit = 0, within = 1s, then = Exit },
}
"""


def run(command, seconds=60, where=None):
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


def c_case(source, work):
    if "usart.h" in source.read_text():
        board = ["arm-none-eabi-gcc", "-mcpu=cortex-m4", "-mthumb", "-O2", *WARN]
        warnings, code = run([*board, "-c", "-o", work / "bug.o", source])
        assert code == 0, warnings
        return {"warnings": warnings}
    program = work / "bug"
    level = "-O0" if source.parent.name == "boeing787" else "-O2"
    warnings, code = run(["gcc", level, *WARN, "-o", program, source])
    assert code == 0, warnings
    output, code = run(["stdbuf", "-oL", program], 5 if source.parent.name == "kettle" else 60)
    return {"warnings": warnings, "output": output, "code": code}


def ada_case(source, work):
    warnings, code = run(["gnatmake", "-q", "-gnatwa", source, "-o", work / "bug"], where=work)
    assert code == 0, warnings
    output, code = run([work / "bug"])
    return {"warnings": warnings, "output": output, "code": code}


def ves_case(source, work, form):
    folder = work / source.stem
    (folder / "src").mkdir(parents=True)
    own = source.parent / "build.ves"
    (folder / "build.ves").write_text(own.read_text() if own.exists() else BUILD % form)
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
    said = {}
    form = os.environ.get("VES_FORMAT", "ELF")
    for case in sorted(p for p in HERE.iterdir() if p.is_dir()):
        said[case.name] = {}
        with tempfile.TemporaryDirectory() as temporary:
            work = pathlib.Path(temporary)
            for source in sorted(case.iterdir()):
                if source.suffix == ".c":
                    said[case.name]["bug"] = c_case(source, work)
                if source.suffix == ".adb":
                    said[case.name]["bug"] = ada_case(source, work)
                if source.suffix == ".ves" and source.name != "build.ves":
                    said[case.name][source.stem] = ves_case(source, work, form)
    (HERE / "said.json").write_text(json.dumps(said, indent=1) + "\n")
    for name, parts in said.items():
        print(name, json.dumps(parts)[:300])


if __name__ == "__main__":
    main()
