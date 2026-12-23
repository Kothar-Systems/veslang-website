"""Runs the images of the benchmarks, each on the machine or the emulator of its platform."""

import os
import subprocess
import threading
import time

from commands import run_build_step
from platforms import PLATFORMS, is_avr, is_board

COUNTER = os.environ.get("COUNTER", "")
CYCLES = os.environ.get("CYCLES", "")
STEP = os.environ.get("STEP", "")
LIMIT = float(os.environ.get("LIMIT", "10"))  # seconds

# The time of a board follows its instructions, so each run waits as long for the serial port.
STEADY_CLOCK = ["-icount", "shift=0"]


def make_emulator_command(platform, image, note=None):
    machine = PLATFORMS[platform]["machine"]

    if not is_board(platform):
        return [*machine, image]

    plugin = ["-plugin", f"{COUNTER},out={note}"] if note else []

    image_option = "-bios" if is_avr(platform) else "-kernel"

    return [*machine, *STEADY_CLOCK, *plugin, image_option, image]


def run_in_emulator(platform, image, note=None):
    """Gives the eight digits an image prints, and waits for the count if there is a note for it."""
    command = make_emulator_command(platform, image, note)
    machine = subprocess.Popen(
        [str(part) for part in command],
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        stdin=subprocess.DEVNULL,
    )

    guard = threading.Timer(LIMIT, machine.kill)
    guard.start()
    digits = machine.stdout.read(9)

    while note and machine.poll() is None and not note.exists():
        time.sleep(0.01)

    guard.cancel()
    machine.kill()
    machine.wait()

    return digits.decode(errors="replace").strip()


def run_in_avr_simulator(platform, image):
    """Gives the digits and the cycles that the chip itself would count."""
    fields = run_build_step([CYCLES, PLATFORMS[platform]["rust_cpu"], image]).split()

    return fields[0], int(fields[1])


def run_by_steps(image):
    """Runs a program of this machine one instruction at a time and counts them."""
    done = subprocess.run([STEP, str(image)], capture_output=True, text=True, timeout=900)

    return done.stdout.strip(), int(done.stderr)
