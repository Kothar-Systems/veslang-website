"""Builds the benchmarks in every language for every platform."""

import os
import pathlib
import re
import shutil

from commands import run_build_step
from link_script import make_link_script
from platforms import PLATFORMS, is_avr

HERE = pathlib.Path(__file__).resolve().parent
VES = os.environ.get("VES", "ves")

# Each way to build has a language, a mode and the ending of its source files.
KINDS = [
    ("Ves", "release", "ves"),
    ("Ves", "release --keep-rules", "ves"),
    ("C", "GCC -O2", "c"),
    ("C", "GCC -Os", "c"),
    ("C", "Clang -O2", "c"),
    ("C", "Clang -Oz", "c"),
    ("C", "GCC -O3", "c"),
    ("C", "Clang -O3", "c"),
    ("C++", "GCC -O2", "cpp"),
    ("C++", "GCC -Os", "cpp"),
    ("Rust", "opt-level=3", "rs"),
    ("Rust", "opt-level=z", "rs"),
    ("Ada", "GNAT -O2", "adb"),
    ("Ada", "GNAT -Os", "adb"),
]

START_KIND = ("C", "GCC -Os", "c")

LEAN_FLAGS = [
    "-ffreestanding", "-ffunction-sections", "-fdata-sections", "-fno-asynchronous-unwind-tables",
    "-fno-unwind-tables", "-fno-stack-protector", "-fno-pic",
]

C_FLAGS = ["-std=c17"]
CPP_FLAGS = ["-std=c++20", "-fno-exceptions", "-fno-rtti", "-fno-threadsafe-statics"]

RUST_FLAGS = [
    "--edition", "2021", "--crate-type", "staticlib", "-C", "panic=abort", "-C", "codegen-units=1",
    "-C", "lto=fat",
]

# Rust writes the path of a source into the program, and the folder must not change its size.
SHORT_PATHS = ["--remap-path-prefix", f"{HERE}/="]

START_FLAGS = ["-fno-builtin", "-fno-tree-loop-distribute-patterns"]
LINK_FLAGS = ["-nostdlib", "-static", "-Wl,--gc-sections,--build-id=none,-s,--no-warn-rwx-segments"]


def make_folder_name(kind):
    _, mode, ending = kind

    return re.sub(r"[^a-z0-9]+", "-", f"{ending} {mode}".lower())


def choose_compiler(platform, kind):
    """The compiler of a kind in C, C++ or Ada with the flags of the platform."""
    language, mode, _ = kind
    flags = PLATFORMS[platform]["flags"]
    c_tools, ada_tools = PLATFORMS[platform]["tools"]

    if "Clang" in mode:
        return ["clang", f"--target={PLATFORMS[platform]['clang']}", *flags]

    if language == "Ada":
        version = "-14" if ada_tools == "aarch64-linux-gnu-" else ""

        return [f"{ada_tools}gcc{version}", *flags]

    if language == "C":
        return [f"{c_tools}gcc", *flags]

    if shutil.which(f"{c_tools}g++"):
        return [f"{c_tools}g++", *flags]

    return [f"{c_tools}gcc", "-B", os.environ["CC1PLUS"], *flags]


def build_ves_image(platform, kind, job, rounds, folder):
    _, mode, _ = kind
    source = folder / f"{job}.ves"
    text = (HERE / job / f"{job}.ves").read_text()
    source.write_text(text.replace("reps uint32 = 1;", f"reps uint32 = {rounds};"))

    image = folder / "image"
    options = ["--keep-rules"] if "keep" in mode else []
    target = PLATFORMS[platform]["ves"]
    run_build_step([VES, "release", *options, "--target", target, source, "-o", image])

    return image


def build_rust_library(work_folder, platform, kind, job, library):
    _, mode, _ = kind
    level = mode.split("=")[1]
    target = PLATFORMS[platform]["rust"]
    cpu = PLATFORMS[platform]["rust_cpu"]
    environment = dict(os.environ)
    flags = [
        *RUST_FLAGS, "-C", f"opt-level={level}", "-C", "relocation-model=static",
        "--target", target, *SHORT_PATHS,
    ]

    if cpu:
        flags += ["-C", f"target-cpu={cpu}"]

    if is_avr(platform):
        environment["RUSTC_BOOTSTRAP"] = "1"
        flags += ["-Z", "unstable-options", "--sysroot", work_folder / f"sysroot-{cpu}"]

    source = HERE / job / f"{job}.rs"
    run_build_step(["rustc", *flags, source, "-o", library], environment=environment)


def build_ada_object(work_folder, platform, kind, job, object_file):
    _, mode, _ = kind
    source = HERE / job / f"{job}.adb"
    runtime = work_folder / ("rts-avr" if is_avr(platform) else "rts")
    command = [
        *choose_compiler(platform, kind), "-c", mode.split()[-1], "-gnat2022", *LEAN_FLAGS,
        f"--RTS={runtime}", f"-I{source.parent}", source, "-o", object_file,
    ]

    run_build_step(command, folder=object_file.parent)


def build_c_object(platform, kind, job, object_file):
    language, mode, ending = kind
    source = HERE / job / f"{job}.{ending}"
    command = [
        *choose_compiler(platform, kind), "-c", mode.split()[-1], *LEAN_FLAGS,
        *(CPP_FLAGS if language == "C++" else C_FLAGS), source, "-o", object_file,
    ]

    run_build_step(command)


def build_object(work_folder, platform, kind, job):
    """The compiled job, which images with other numbers of rounds share."""
    language, _, _ = kind
    folder = work_folder / platform / make_folder_name(kind) / job
    object_file = folder / ("bench.a" if language == "Rust" else f"{job}.o")

    if object_file.exists():
        return object_file

    folder.mkdir(parents=True, exist_ok=True)

    if language == "Rust":
        build_rust_library(work_folder, platform, kind, job, object_file)
    elif language == "Ada":
        build_ada_object(work_folder, platform, kind, job, object_file)
    else:
        build_c_object(platform, kind, job, object_file)

    return object_file


def build_start(work_folder, platform, rounds):
    """The start-up code of a platform, with its link script beside it."""
    folder = work_folder / "start"
    object_file = folder / f"{platform}-{rounds}.o"

    if object_file.exists():
        return object_file

    folder.mkdir(exist_ok=True)
    layout = make_link_script(PLATFORMS[platform]["memory"], is_avr(platform))
    (folder / f"{platform}.ld").write_text(layout)

    defines = [f"-D{define}" for define in [*PLATFORMS[platform]["defines"], f"REPS={rounds}"]]
    unfinished_file = object_file.with_suffix(f".{os.getpid()}.o")
    command = [
        *choose_compiler(platform, START_KIND), "-c", "-Os", *LEAN_FLAGS, *START_FLAGS, *defines,
        HERE / "start" / "start.c", "-o", unfinished_file,
    ]

    run_build_step(command)
    unfinished_file.rename(object_file)

    return object_file


def build_image(work_folder, platform, kind, job, rounds=1):
    language, _, _ = kind
    folder = work_folder / platform / make_folder_name(kind) / f"{job}-{rounds}"
    folder.mkdir(parents=True, exist_ok=True)

    if language == "Ves":
        return build_ves_image(platform, kind, job, rounds, folder)

    job_object = build_object(work_folder, platform, kind, job)
    start_object = build_start(work_folder, platform, rounds)
    layout = work_folder / "start" / f"{platform}.ld"
    libraries = [] if platform == "x86-32" else ["-lgcc"]
    image = folder / "image"
    command = [
        *choose_compiler(platform, START_KIND), *LINK_FLAGS, "-T", layout,
        start_object, job_object, *libraries, "-o", image,
    ]

    run_build_step(command)

    return image
