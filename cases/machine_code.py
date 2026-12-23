"""Reads the machine code of a part of an Arm program."""

import re

from commands import run_command

DISASSEMBLER = [
    "arm-none-eabi-objdump", "-b", "binary", "-m", "arm", "-M", "force-thumb", "-D",
]


def read_instructions(program):
    """The address, the name and the operands of each instruction."""
    dump, _ = run_command([*DISASSEMBLER, program])
    rows = [line.split("\t") for line in dump.split("\n") if line.count("\t") >= 2]

    return [
        (row[0].strip(" :"), row[2].strip(), row[3] if len(row) > 3 else "") for row in rows
    ]


def format_instruction(name, operands, addresses):
    """One line of code, where a jump to an address of the part goes to the label loop."""
    short_name = name.removesuffix(".w").removesuffix(".n")
    short_operands = re.sub(
        r"0x([0-9a-f]+)$",
        lambda target: "loop" if target[1] in addresses else target[0],
        operands.split("@")[0].strip(),
    )

    return f"{short_name:6} {short_operands}".rstrip()


def read_machine_code(program, first_name, last_name):
    """The instructions from the first one of a name up to the next one of another."""
    instructions = read_instructions(program)
    names = [name for _, name, _ in instructions]
    start = names.index(first_name)
    end = names.index(last_name, start)

    part = instructions[start:end]
    addresses = {address for address, _, _ in part}
    all_operands = " ".join(operands for _, _, operands in part)
    code_lines = []

    for address, name, operands in part:
        if re.search(rf"0x{address}\b", all_operands):
            code_lines.append("loop:")

        code_lines.append(format_instruction(name, operands, addresses))

    return code_lines
