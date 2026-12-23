"""How long the compilers take, and how large they and their programs are."""

from builder.figures import make_bars
from builder.paths import BENCH, read_json

# Seconds by language and compiler.
BUILD_TIMES = read_json(BENCH / "buildtime.json")

# Bytes of the compiler, its library and a program that says hello.
SIZES = read_json(BENCH / "version6_sizes.json")
VES_BYTES = SIZES["compiler"] + SIZES["library"]


def format_build_time(build):
    return f"{BUILD_TIMES[build]:.2f}"


def make_build_time_bars():
    bars = [
        ("Ves", "with its checks", BUILD_TIMES["Ves"]),
        ("C", "GCC -O2", BUILD_TIMES["C GCC -O2"]),
        ("C++", "GCC -O2", BUILD_TIMES["C++ GCC -O2"]),
        ("Ada", "GNAT -O2", BUILD_TIMES["Ada GNAT -O2"]),
        ("C", "Clang -O2", BUILD_TIMES["C Clang -O2"]),
        ("Rust", "opt-level=3", BUILD_TIMES["Rust opt-level=3"]),
    ]

    return make_bars(sorted(bars, key=lambda bar: bar[2]), "s", is_speed=True)


def format_compiler_megabytes():
    return f"{VES_BYTES / 1_000_000:.1f}"


def make_compiler_size_bars():
    bars = [
        ("Ves", "with its library", VES_BYTES),
        ("GCC", "C and C++ for Arm", 74693504),
        ("Rust", "rustc and LLVM", 372982480),
    ]

    return make_bars(bars, "bytes")


def make_hello_size_bars():
    bars = [
        ("Ves", "", SIZES["hello"]),
        ("C", "GCC, static", 676288),
        ("Ada", "GNAT, static", 1109272),
        ("Rust", "static", 1119664),
        ("C++", "GCC, static", 1799368),
    ]

    return make_bars(bars, "bytes")
