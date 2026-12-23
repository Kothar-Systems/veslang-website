# Boards and networks
> Links between boards, commands that run once, shared work and restarts in order.

Boards lose bytes, get reset and go quiet. This part of the standard library deals with that. It's called Alph, so its modules start with `Alph::`, and a program holds only the ones it calls.

| Module | What it does |
|---|---|
| `Link` | Carries messages between two boards, once each and in order. |
| `Command` | One board asks another to act, and hears what became of it. |
| `Once` | Makes a command run at most once, also through a reset. |
| `Parcel` | Sends images and logs in pieces, and goes on where a reset stopped it. |
| `Seal` | Keeps messages secret and refuses old ones. |
| `Cluster` | Lets 2 to 8 boards share their work with no leader. |
| `Watch` | Says who has gone quiet and who came back. |
| `Startup` | Counts starts, and says when to start in a safe way after too many. |
| `Recovery` | Stops and starts the parts of a system in order. |
| `Frame` | Makes one message into bytes with a check. It finds up to 5 wrong bits. |

## Networks

Two more modules are written and in their tests. They come into the library when those pass.

| Module | What it will do |
|---|---|
| `Alph::MQTT` | Talks to an MQTT broker over any line of bytes: TCP, a modem on a serial port or a USB cable. |
| `Alph::Net` | Opens TCP connections on Linux, in both directions. |

## How a program uses it

No part of Alph touches a device or a clock. Your reactor gives it bytes and the time. So the same code runs on a board and in a test on your computer.

## Two boards

A rover gives its arm two orders. Here both ends run in one program, and `carry` stands for the wire.

```ves title=src/main.ves
use Alph::Link

pace: Link::Pace = Link::Pace { patience = 20, longest = 200, idle = 500 }

var rover_link: Link::End<32, 4> $ {
    zeroed
}

var arm_link: Link::End<32, 4> $ {
    zeroed
}

carry(
    change from: Link::End<32, 4>,
    change to: Link::End<32, 4>,
    change out: Stdout,
    now: u32,
) = none {
    var line: Bounded<u8, 32> = Bounded()
    _ = Link::transmit(from, now, line)
    for byte in line {
        when Link::receive(to, byte, now) {
            Message -> {
                Linux::write_bytes(out, to.arrived.message)
                Linux::write(out, 0x0A)
            }
            Opened(_) -> Linux::write_bytes(out, "opened\n")
            Update -> none
            NoNews -> none
        }
    }
}

reactor Main {
    owns out: Stdout = stdout
    owns rover: Link::End<32, 4> = rover_link
    owns arm: Link::End<32, 4> = arm_link

    on start {
        Link::open(rover, 1, 7, pace, 0)
        Link::open(arm, 2, 3, pace, 0)
        _ = Link::send(rover, "raise the arm")
        _ = Link::send(rover, "close the grip")
        for now in 1..100 {
            carry(rover, arm, out, now)
            carry(arm, rover, out, now)
        }

        Linux::exit(0)
    }
}
```

```out
opened
opened
raise the arm
close the grip
```

`send` keeps a message until the other board has it. `Link::update` keeps only the newest value, so an old reading never holds up a fresh one. `Opened` means that the other board has started again and remembers nothing, so send it your settings once more.

## Commands that run once

A command carries a ticket. The board that acts looks it up in its ledger first, and the ledger knows seven answers:

| Answer | What it means |
|---|---|
| `Run` | It's new. Do it, then call `finish`. |
| `Answered` | It's done, and here is the answer again. |
| `Running` | It has started. |
| `InDoubt` | A reset cut it off. Look before you do it again. |
| `Forgotten` | The ticket is too old, so refuse it. |
| `Busy` | There's no room now. |
| `Elsewhere` | The ticket is for another ledger, such as the one of a board you replaced. |

`Once::ask` takes a function that stores the ledger, and no command starts before that has worked. [Best features](best.html#a-command-that-must-not-run-twice) has a program.

## Work shared between boards

Every board holds the same plan. A duty lists the boards that can do it, the first choice first.

```ves
use Alph::Cluster
use Alph::Cluster::Plan

plan: [Plan::Duty<3>; 3] = [
    Plan::Duty { boards = [0, 1, 2], kind = Exclusive, load = 30 },
    Plan::Duty { boards = [1, 2, 0], kind = Shared, load = 50 },
    Plan::Duty { boards = [2, 0, 1], kind = Shared, load = 40 },
]

check Plan::worst_load(plan, 3, 1) <= 100

pace: Cluster::Pace = Cluster::Pace { beat = 50, silence = 200, settle = 250, lease = 300 }

drives_motor(board: Cluster::Cluster<3, 3>, now: u32) = bool {
    Cluster::holds(board, plan, 0, now)
}
```

Each board says a few times a second that it's there, and works out from what it hears who does what. Two boards may do a `Shared` duty for a moment. An `Exclusive` duty needs the votes of more than half of all boards, so two never drive one motor. When too few boards are left, nobody does.

Ask `holds` each time before you act. The answer ends by itself when a board is cut off.

The boards' clocks have to agree within 5 percent, and no two boards may have the same number.

## Sealed messages

`Link` finds damage. It doesn't stop somebody who sends on your line. `Seal` does, with ChaCha20-Poly1305 and a new key at each start. The same message played back later is refused. `Cluster::Ring` does it for a whole cluster.

## Restarts in order

`needs` has one bit for each earlier part. The build checks that the list has no circle:

```ves
use Alph::Recovery

parts: [Recovery::Part; 3] = [
    Recovery::Part { needs = 0, limit = 3, steady = 10_000, pause = 50, patience = 200 },
    Recovery::Part { needs = 1, limit = 3, steady = 10_000, pause = 50, patience = 200 },
    Recovery::Part { needs = 3, limit = 3, steady = 10_000, pause = 50, patience = 200 },
]

check Recovery::is_ordered(parts)
```

Part 1 fails, so `Recovery` stops what needs it first, then brings both back:

```out
stop part 2
stop part 1
start part 1
start part 2
```

## Tests

- We reset an emulated Feather 268 times at random moments while a computer gave it commands. 908 commands ran, and none ran twice.
- Clusters went through 6,000 random worlds with 26,438 restarts and beats that were lost, late or repeated. No motor had two boards.
- We played 118,168 old messages at `Seal`. It took none of them.

None of it has run on a physical board.
