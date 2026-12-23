"""The exhibit of three boards that share work."""

import json

from builder.results import read_rows

CLUSTER = read_rows("cluster/cluster.json")
DUTIES = [("drives the motor", 30), ("runs the camera", 50), ("draws the map", 40)]
SWITCHED = 3000


def make_cluster():
    """Three boards that share work, with what the program recorded for each loss and return."""
    first = next(row for row in CLUSTER if row["before"] == 7)["changes"][:3]
    has = {duty: boards for _, duty, boards in first}
    out = ['<div class="cluster"><p class="scale"><span>0 %</span>']
    out.append("<span>all of its time, 100 %</span></p>")

    for board in range(3):
        held = [has[duty] >> board & 1 for duty in range(3)]
        load = sum(size for (_, size), on in zip(DUTIES, held) if on)
        out.append(
            f'<div class="board"><p class="name">Board {board}<span class="load">busy {load} % of '
            f'the time</span></p><ul class="duties">'
        )

        for duty, ((name, size), on) in enumerate(zip(DUTIES, held)):
            whose = "" if duty == board else f"<i>for board {duty}</i>"
            out.append(
                f'<li class="{"on" if on else ""}" style="--load:{size}">'
                f"<b>{name}</b><span>{size} %</span>{whose}</li>"
            )

        out.append('</ul><button class="button" type="button" hidden>')
        out.append(f"Switch board {board} off</button></div>")

    out.append('<ol class="news" aria-live="polite"><li>All three boards are on, and each does ')
    out.append("its own job.</li></ol>")
    out.append('<table class="rows same">')

    for board in range(3):
        row = next(
            record for record in CLUSTER if record["before"] == 7 and record["board"] == board
        )
        at, duty, boards = row["changes"][-1]
        out.append(
            f"<tr><td>Board {board} goes off</td>"
            f"<td>Board {boards.bit_length() - 1} {DUTIES[duty][0]}</td>"
            f"<td>after {at - SWITCHED} ms</td></tr>"
        )

    out.append("</table>")
    rows = json.dumps(CLUSTER, separators=(",", ":"))

    return "".join(out) + f'<script type="application/json">{rows}</script></div>'
