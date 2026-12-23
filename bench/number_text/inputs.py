"""The numbers that the programs turn into text and back, and the files that hold them."""

import json
import random
import struct

COUNT = 220

C_KINDS = {
    "singles": ("uint32_t", "u"),
    "doubles": ("uint64_t", "ull"),
    "wholes": ("uint64_t", "ull"),
}

RUST_KINDS = {"singles": "u32", "doubles": "u64", "wholes": "u64"}


def read_bits(number, kind):
    """The bits of a float as a whole number, where the kind is f or d as in struct."""
    return int.from_bytes(struct.pack("<" + kind, number), "little")


def make_double(bits):
    return struct.unpack("<d", struct.pack("<Q", bits))[0]


def make_shortest_text(bits):
    """The text with the fewest digits that reads back as this f32."""
    number = struct.unpack("<f", struct.pack("<I", bits))[0]
    texts = (f"{number:.{digits}g}" for digits in range(1, 10))

    return next(text for text in texts if read_bits(float(text), "f") == bits)


def choose_short_numbers(generator):
    """Numbers below 10,000 with two places behind the point, and short whole numbers."""
    texts = [f"{generator.randrange(1, 1_000_000) / 100:.2f}" for _ in range(COUNT)]

    return {
        "singles": [read_bits(float(text), "f") for text in texts],
        "doubles": [read_bits(float(text), "d") for text in texts],
        "wholes": [generator.randrange(1, 100_000) for _ in range(COUNT)],
    }


def choose_any_numbers(generator):
    """Any positive float by its bits, and any whole number of 64 bits."""
    return {
        "singles": [generator.randrange(0x7F80_0000) for _ in range(COUNT)],
        "doubles": [generator.randrange(0x7FF0_0000_0000_0000) for _ in range(COUNT)],
        "wholes": [generator.randrange(1 << 64) for _ in range(COUNT)],
    }


def make_inputs(kind):
    generator = random.Random(20261223)
    choose_numbers = choose_short_numbers if kind == "short" else choose_any_numbers
    numbers = choose_numbers(generator)

    return {
        **numbers,
        "single_texts": [make_shortest_text(bits) for bits in numbers["singles"]],
        "double_texts": [repr(make_double(bits)) for bits in numbers["doubles"]],
        "whole_texts": [str(whole) for whole in numbers["wholes"]],
    }


def name_texts(name):
    return name.removesuffix("s") + "_texts"


def format_rows(cells):
    return "".join(f"    {cell},\n" for cell in cells)


def make_c_header(inputs):
    header = "#include <stdint.h>\n"

    for name, (kind, ending) in C_KINDS.items():
        numbers = format_rows(f"{number}{ending}" for number in inputs[name])
        texts = format_rows(json.dumps(text) for text in inputs[name_texts(name)])
        header += f"static const {kind} {name}[] = {{\n{numbers}}};\n"
        header += f"static const char *const {name_texts(name)}[] = {{\n{texts}}};\n"

    return header


def make_rust_list(name, kind, cells):
    return f"static {name.upper()}: [{kind}; {len(cells)}] = [\n{format_rows(cells)}];\n"


def make_rust_file(inputs):
    rust = ""

    for name, kind in RUST_KINDS.items():
        texts = [json.dumps(text) for text in inputs[name_texts(name)]]
        rust += make_rust_list(name, kind, inputs[name])
        rust += make_rust_list(name_texts(name), "&str", texts)

    return rust


def write_inputs(folder, inputs):
    (folder / "inputs.h").write_text(make_c_header(inputs))
    (folder / "inputs.rs").write_text(make_rust_file(inputs))
    (folder / "given.json").write_text(json.dumps(inputs))
