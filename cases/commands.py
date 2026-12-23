"""Runs the tools that the cases need, with a limit on their time."""

import pathlib
import subprocess

HERE = pathlib.Path(__file__).resolve().parent


def run_command(command, seconds=30, folder=None):
    """Gives the output and the exit code, or None as the code when time ran out."""

    try:
        done = subprocess.run(
            command,
            cwd=folder,
            capture_output=True,
            text=True,
            timeout=seconds,
            stdin=subprocess.DEVNULL,
        )
    except subprocess.TimeoutExpired as timeout:
        return (timeout.stdout or b"").decode().strip(), None

    output = done.stdout + done.stderr

    return output.replace(str(HERE), "cases").strip(), done.returncode
