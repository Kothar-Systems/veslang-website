"""Counts the instructions of a program that QEMU runs for Linux."""

from commands import run_command

EMULATOR = ["qemu-arm", "-cpu", "cortex-m4"]
TRACE = ["-one-insn-per-tb", "-d", "nochain,exec", "-D"]


def count_trace_lines(note):
    """Each traced line is one instruction. The note takes much room, so it goes."""

    with note.open() as lines:
        count = sum(1 for line in lines if line.startswith("Trace"))

    note.unlink()

    return count


def count_instructions(program, note):
    run_command([*EMULATOR, *TRACE, note, program])

    return count_trace_lines(note)
