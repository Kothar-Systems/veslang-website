"""Makes the parts of Ada and Rust that their toolchains lack for some boards."""

import os
import shutil

from commands import run_build_step
from platforms import GNAT

GNAT_RUNTIME = GNAT / "arm-elf/arm-eabi/lib/gnat/light-cortex-m0/gnat"
ADA_SPECS = ("system.ads", "interfac.ads", "ada.ads")
AVR_CPUS = ("atmega328p", "atmega2560")
CARGO_FILE = """[package]
name = "none"
version = "0.0.0"
edition = "2021"
[profile.release]
panic = "abort"
codegen-units = 1
lto = "fat"
"""


def write_ada_runtime(folder, memory_size=None):
    """The three package specs every program needs, from the runtime of the Cortex-M0."""
    (folder / "adainclude").mkdir(parents=True, exist_ok=True)
    (folder / "adalib").mkdir(exist_ok=True)

    for name in ADA_SPECS:
        text = (GNAT_RUNTIME / name).read_text(encoding="latin-1")

        if memory_size and name == "system.ads":
            text = text.replace("2 ** Word_Size;", f"{memory_size};")

        (folder / "adainclude" / name).write_text(text, encoding="latin-1")


def write_ada_runtimes(work_folder):
    write_ada_runtime(work_folder / "rts")
    write_ada_runtime(work_folder / "rts-avr", "2 ** 16")


def write_empty_crate(folder):
    (folder / "src").mkdir(parents=True, exist_ok=True)
    (folder / "Cargo.toml").write_text(CARGO_FILE)
    (folder / "src/lib.rs").write_text("#![no_std]\n")


def build_rust_core(work_folder, cpu):
    """Rust ships no core library for AVR, so build it from the sources of the toolchain."""
    system_root = work_folder / f"sysroot-{cpu}"
    library_folder = system_root / "lib/rustlib/avr-none/lib"

    if library_folder.exists():
        return

    crate = work_folder / f"core-{cpu}"
    write_empty_crate(crate)
    run_build_step(
        ["cargo", "build", "--release", "--target", "avr-none", "-Z", "build-std=core"],
        folder=crate,
        environment={
            **os.environ,
            "RUSTC_BOOTSTRAP": "1",
            "RUSTFLAGS": f"-C target-cpu={cpu}",
        },
    )

    # The rename comes last, so a stopped build leaves no folder that looks whole.
    unfinished_folder = system_root / "part"
    unfinished_folder.mkdir(parents=True)

    for library in (crate / "target/avr-none/release").rglob("lib*.r*"):
        shutil.copy(library, unfinished_folder)

    library_folder.parent.mkdir(parents=True)
    unfinished_folder.rename(library_folder)


def build_rust_cores(work_folder):
    for cpu in AVR_CPUS:
        build_rust_core(work_folder, cpu)
