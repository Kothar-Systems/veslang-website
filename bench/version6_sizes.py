#!/usr/bin/env python3
"""Measures the size of the compiler, of its library and of a program that prints Hello."""

import argparse
import json
import os
import pathlib

from commands import run_command
from project_folders import HERE, VES, build_project, write_project

HELLO = """reactor Main {
    owns out: Stdout = stdout

    on start {
        Linux::write_bytes(out, "Hello\\n")
        Linux::exit(0)
    }
}

"""

LIBRARY_FOLDERS = ("core", "stdlib", "targets", "boards", "chips")


def build_hello(folder):
    write_project(folder, "LinuxX86_64", {"main.ves": HELLO})
    program = build_project(folder)
    text = run_command([program])
    assert text == "Hello\n", text

    return program


def measure_library(compiler):
    """The bytes of all sources in the folders beside the build folder of the compiler."""
    compiler_folder = compiler.resolve().parent.parent

    return sum(
        source.stat().st_size
        for name in LIBRARY_FOLDERS
        for source in (compiler_folder / name).rglob("*.ves")
    )


def read_arguments():
    parser = argparse.ArgumentParser(
        description=__doc__,
        epilog="VES names the compiler. OUT names the file in bench for the results.",
    )

    parser.add_argument("work", type=pathlib.Path, help="folder for the program")

    return parser.parse_args()


def main():
    arguments = read_arguments()
    hello = build_hello(arguments.work / "hello")
    compiler = pathlib.Path(VES)
    sizes = {
        "compiler": compiler.stat().st_size,
        "library": measure_library(compiler),
        "hello": hello.stat().st_size,
    }

    store = HERE / os.environ.get("OUT", "version6_sizes.json")
    store.write_text(json.dumps(sizes) + "\n")
    print(sizes)


if __name__ == "__main__":
    main()
