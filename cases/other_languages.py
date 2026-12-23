"""Builds and runs the bugs in C, C++, Rust and Ada."""

import signal

from commands import run_command

WARNINGS = ["-Wall", "-Wextra", "-Wconversion"]
HOST_C = ["gcc", "-O2", *WARNINGS]
BOARD_C = ["arm-none-eabi-gcc", "-mcpu=cortex-m4", "-mthumb", "-c", "-O2", *WARNINGS]
CPP = ["g++", "-std=c++20", "-O2", *WARNINGS]
RUST = ["rustc", "--edition", "2024", "-C", "opt-level=2"]
ADA = ["gnatmake", "-q", "-gnat2022", "-gnatwa", "-O2"]
LANGUAGES = (".c", ".cpp", ".rs", ".adb")
CRASHES = (-signal.SIGSEGV, -signal.SIGABRT)


def choose_compiler(source):
    """The compiler with its flags. The code for a chip is compiled and never linked."""

    if source.suffix == ".c":
        return BOARD_C if "usart.h" in source.read_text() else HOST_C

    if source.suffix == ".cpp":
        return [*CPP, "-c"] if source.parent.name == "chip" else CPP

    if source.suffix == ".rs":
        return RUST

    return [*ADA, f"-I{source.parent}"]


def judge_run(warnings, code, output):
    if "light off" in output:
        return "Cleans up"

    if "ready: yes" in output:
        return "Gets it right"

    if code in CRASHES:
        return "Crashes"

    if code not in (0, None):
        return "Stops as it runs"

    return "Warns" if warnings else "Builds"


def record_bug(source, work_folder):
    """What the compiler said about one program and what the program did."""
    program = work_folder / f"bug{source.suffix[1:]}"
    compiler = choose_compiler(source)
    command = [*compiler, "-o", program, source]
    warnings, build_code = run_command(command, folder=work_folder)

    if build_code != 0:
        return {"warnings": warnings, "verdict": "Won't build"}

    if "-c" in compiler:
        return {"warnings": warnings, "verdict": judge_run(warnings, 0, "")}

    seconds = 5 if source.parent.name == "thruster" else 30
    output, code = run_command(["stdbuf", "-oL", program], seconds)

    return {
        "warnings": warnings,
        "output": "Segmentation fault" if code == -signal.SIGSEGV else output,
        "code": code,
        "verdict": judge_run(warnings, code, output),
    }
