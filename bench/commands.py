"""Runs the tools that build and measure the benchmarks."""

import re
import subprocess
import sys


def run_command(command, given=None):
    """Runs a tool to its end, or ends this script with what the tool said."""
    done = subprocess.run(
        [str(part) for part in command],
        input=given,
        capture_output=True,
        text=True,
    )

    if done.returncode:
        sys.exit(f"{command[0]}: {(done.stdout + done.stderr)[:1500]}")

    return done.stdout


def run_build_step(command, folder=None, environment=None):
    """Runs a tool with 600 seconds at most, and raises its first line about an error."""
    done = subprocess.run(
        [str(part) for part in command],
        capture_output=True,
        text=True,
        stdin=subprocess.DEVNULL,
        timeout=600,
        cwd=folder,
        env=environment,
    )

    if done.returncode:
        lines = (done.stderr + done.stdout).strip().split("\n")
        error_lines = [line for line in lines if re.search("error|undefined|fault|overflow", line)]

        raise RuntimeError((error_lines or lines)[0][:300])

    return done.stdout
