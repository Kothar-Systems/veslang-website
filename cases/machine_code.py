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


def find_jump_targets(instructions):
    """Every address that some instruction jumps to."""
    jumps = [operands for _, name, operands in instructions if re.match(r"b(?!l|kpt|fi|ic)", name)]

    return {jump[2:] for jump in jumps if jump.startswith("0x")}


def read_block(instructions, start_address):
    """The instructions from an address up to the next one that something jumps to."""
    targets = find_jump_targets(instructions)
    addresses = [address for address, _, _ in instructions]
    start = end = addresses.index(start_address)

    while end == start or addresses[end] not in targets:
        end += 1

    return instructions[start:end]


def format_part(part):
    """The code lines of a part, with a label in front of the address that it jumps back to."""
    addresses = {address for address, _, _ in part}
    all_operands = " ".join(operands for _, _, operands in part)
    code_lines = []

    for address, name, operands in part:
        if re.search(rf"0x{address}\b", all_operands):
            code_lines.append("loop:")

        code_lines.append(format_instruction(name, operands, addresses))

    return code_lines


def read_machine_code(program, first_name, jump_name):
    """The instructions from the first one of a name to the next jump, and those it jumps to."""
    instructions = read_instructions(program)
    names = [name for _, name, _ in instructions]
    start = names.index(first_name)
    end = names.index(jump_name, start)
    jump_target = instructions[end][2].removeprefix("0x")

    return format_part(instructions[start:end] + read_block(instructions, jump_target))
