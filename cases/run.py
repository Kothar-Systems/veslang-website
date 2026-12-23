#!/usr/bin/env python3
"""VES=ves python3 cases/run.py [case ...] builds and runs each bug and writes said.json."""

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
        said = done.stdout + done.stderr

        return said.replace(str(HERE), "cases").strip(), done.returncode
    except subprocess.TimeoutExpired as late:
        return (late.stdout or b"").decode().strip(), None


def compiler(source, program):
    board = "usart.h" in source.read_text()

    return {
        ".c": ["arm-none-eabi-gcc", *ARM, "-O2", *WARN] if board else ["gcc", "-O2", *WARN],
        ".cpp": ["g++", "-std=c++20", "-O2", *WARN],
        ".rs": ["rustc", "--edition", "2024", "-C", "opt-level=2"],
        ".adb": ["gnatmake", "-q", "-gnat2022", "-gnatwa", "-O2", f"-I{source.parent}"],
    }[source.suffix] + ["-o", program, source]


def verdict(built, warnings, code, output):
    if not built:
        return "Won't build"

    if "light off" in output:
        return "Cleans up"

    if "ready: yes" in output:
        return "Gets it right"

    if code in CRASHES:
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

    late = 5 if source.parent.name == "thruster" else 30
    output, code = run(["stdbuf", "-oL", program], late)
    result = {"warnings": says, "output": output, "code": code}
    result["verdict"] = verdict(True, says, code, output)

    if code == -signal.SIGSEGV:
        result["output"] = "Segmentation fault"

    return result


REPORT = {
    "flash": r"(\d+) of \d+ bytes of flash",
    "stack": r"(\d+) bytes in all",
    "longest": r"on input \w+: (\d+) cycles",
}


def read_report(folder):
    """What the build knows about the size, the stack and the longest wait of a program."""
    text = run([VES, "report", folder])[0]

    return {name: int(re.search(pattern, text).group(1)) for name, pattern in REPORT.items()}


RIGHT = {"fix", "patterns", "registers", "instructions"}


def read_machine_code(program, first, last):
    """The instructions of a program from the first one of a name to the next one of another."""
    dump = run(["arm-none-eabi-objdump", "-b", "binary", "-m", "arm", "-M", "force-thumb", "-D",
                program])[0]
    lines = [line.split("\t") for line in dump.split("\n") if line.count("\t") >= 2]
    names = [line[2].strip() for line in lines]
    start = names.index(first)
    end = names.index(last, start)
    addresses = {line[0].strip(" :"): place for place, line in enumerate(lines[start:end])}
    out = []
    dump_text = " ".join(line[3] for line in lines[start:end] if len(line) > 3)
    targets = {name for name in addresses if re.search(rf"0x{name}\b", dump_text)}

    for line in lines[start:end]:
        if line[0].strip(" :") in targets:
            out.append("loop:")

        operands = line[3].split("@")[0].strip() if len(line) > 3 else ""
        operands = re.sub(r"0x([0-9a-f]+)$", lambda to: "loop" if to[1] in addresses else to[0],
                          operands)
        out.append(f"{line[2].strip().removesuffix('.w').removesuffix('.n'):6} {operands}".rstrip())

    return out


def ves(source, work):
    folder = work / source.stem
    (folder / "src").mkdir(parents=True)
    own = source.parent / "build.ves"
    (folder / "build.ves").write_text(own.read_text() if own.exists() else BUILD)
    shutil.copy(source, folder / "src" / "main.ves")
    says, code = run([VES, "build", folder])
    echo = re.compile(r"\s|help:|\d+ functions of|Made ")
    lines = [line for line in says.split("\n") if line and not echo.match(line)]
    assert (code == 0) == (source.stem in RIGHT), f"{source}: {says}"
    result = {"says": lines, "code": code}

    if source.stem == "instructions":
        result["machine"] = read_machine_code(folder / "build" / "program", "rbit", "b.n")

    if source.stem == "fix" and "deadline" in source.read_text():
        result["report"] = read_report(folder)

    if source.stem == "fix" and "Linux::exit" in source.read_text():
        built = [file for file in folder.rglob("*") if file.is_file() and os.access(file, os.X_OK)]
        result["output"] = run([built[0]])[0]

    return result


def main():
    store = HERE / "said.json"
    said = json.loads(store.read_text()) if store.exists() else {}
    chosen = sys.argv[1:] or sorted(
        case_folder.name for case_folder in HERE.iterdir() if any(case_folder.glob("*.ves"))
    )

    for name in chosen:
        case = HERE / name

        with tempfile.TemporaryDirectory() as temporary:
            work = pathlib.Path(temporary)
            found = {}

            for source in sorted(case.iterdir()):
                if source.stem == "bug" and source.suffix in (".c", ".cpp", ".rs", ".adb"):
                    found[source.suffix[1:]] = other(source, work)

                if source.suffix == ".ves" and source.name != "build.ves":
                    found[source.stem] = ves(source, work)

        if "c" in found or "adb" in found:
            found["bug"] = found.get("c") or found["adb"]

        said[name] = found

    store.write_text(json.dumps(said, indent=1, sort_keys=True) + "\n")

    for name in chosen:
        row = [said[name].get(kind, {}).get("verdict", "") for kind in ("c", "cpp", "rs", "adb")]
        print(f"{name:12}", " | ".join(f"{one:16}" for one in row))


if __name__ == "__main__":
    main()
