"""The exhibit of three boards that share work."""

import json

from builder.results import read_rows

# Each change holds a time in ms, a duty and the boards that have it from then on, one bit each.
CLUSTER = read_rows("cluster/cluster.json")
DUTIES = [("drives the motor", 30), ("runs the camera", 50), ("draws the map", 40)]
BOARDS = range(3)
ALL_BOARDS = 0b111
SWITCH_TIME = 3000


def find_loss(board):
    """The changes when a board goes off while all three are on."""
    return next(
        row["changes"]
        for row in CLUSTER
        if row["before"] == ALL_BOARDS and row["board"] == board
    )


def list_first_duties(board):
    """Whether the board has each duty while all three are on."""
    first_changes = find_loss(board)[:len(DUTIES)]
    owners = {duty: boards for _, duty, boards in first_changes}

    return [bool(owners[duty] >> board & 1) for duty in range(len(DUTIES))]


def make_duty(duty, board, is_on):
    name, load = DUTIES[duty]
    owner = "" if duty == board else f"<i>for board {duty}</i>"

    return (
        f'<li class="{"on" if is_on else ""}" style="--load:{load}">'
        f"<b>{name}</b><span>{load} %</span>{owner}</li>"
    )


def make_board(board):
    has_duty = list_first_duties(board)
    busy = sum(load for (_, load), is_on in zip(DUTIES, has_duty) if is_on)
    duties = "".join(make_duty(duty, board, is_on) for duty, is_on in enumerate(has_duty))

    return (
        f'<div class="board"><p class="name">Board {board}<span class="load">busy {busy} % of '
        f'the time</span></p><ul class="duties">{duties}</ul>'
        f'<button class="button" type="button" hidden>Switch board {board} off</button></div>'
    )


def make_loss_row(board):
    time, duty, boards = find_loss(board)[-1]
    next_owner = boards.bit_length() - 1
    name, _ = DUTIES[duty]

    return (
        f"<tr><td>Board {board} goes off</td>"
        f"<td>Board {next_owner} {name}</td>"
        f"<td>after {time - SWITCH_TIME} ms</td></tr>"
    )


def make_cluster():
    """The page's script plays the record of each loss and return, which goes along as JSON."""
    boards = "".join(map(make_board, BOARDS))
    loss_rows = "".join(map(make_loss_row, BOARDS))
    record = json.dumps(CLUSTER, separators=(",", ":"))

    return (
        '<div class="cluster"><p class="scale"><span>0 %</span>'
        f"<span>all of its time, 100 %</span></p>{boards}"
        '<ol class="news" aria-live="polite"><li>All three boards are on, and each does '
        "its own job.</li></ol>"
        f'<table class="rows same">{loss_rows}</table>'
        f'<script type="application/json">{record}</script></div>'
    )
