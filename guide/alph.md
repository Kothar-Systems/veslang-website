# Boards and networks
> Links between boards, MQTT, web pages, a firewall, commands that run once, shared work and restarts in order.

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
| `MQTT` | Talks to an MQTT broker over any line of bytes: TCP, a modem on a serial port or a USB cable. |
| `Net` | Opens TCP connections on Linux, in both directions. |
| `TCP`, `UDP`, `IP` | Let a board talk to any computer, over a network card or a cable. |
| `HTTP` | Reads what a browser asks and writes the answer. `HTTP::WebServer` looks after several visitors at once. |
| `TLS` | Asks a server over a sealed connection. |
| `DNS` | Finds the address behind a name such as `example.com`. |
| `DHCP` | Gets an address for a board, or gives them out. |
| `SNTP` | Gets the time of day from a server. |
| `Router` | Sends packets from one cable to another, with a firewall. |
| `Readings` | Keeps measurements while nobody is there to take them, and hands them over in order. |
| `Frame` | Makes one message into bytes with a check. It finds up to 5 wrong bits in a message. |

## How a program uses it

`Net` calls Linux. No other part of Alph touches a device or a clock: your reactor gives it bytes and the time. So the same code runs on a board and in a test on your computer.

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

## MQTT

This program joins a broker, says every second that the rover is driving, and prints the orders that come:

```ves title=src/main.ves
use Alph::MQTT
use Alph::Net

broker: Net::Address = Net::Address { host = [127, 0, 0, 1], port = 1883 }

var client_memory: MQTT::Client<256, 40> $ {
    zeroed
}

var stream_memory: Net::Stream<256> $ {
    zeroed
}

reactor Main {
    owns out: Stdout = stdout
    owns client: MQTT::Client<256, 40> = client_memory
    owns stream: Net::Stream<256> = stream_memory
    var is_greeted: bool = false

    on start {
        MQTT::open(client, 20)
        _ = MQTT::subscribe(client, "rover/orders", AtLeastOnce)
        Net::clear(stream)
    }

    on every 1s {
        when Net::update_stage(stream) {
            Closed -> {
                is_greeted = false
                Net::open(stream, broker)
            }
            _ -> none
        }

        _ = MQTT::publish(client, "rover/state", "driving", AtLeastOnce, false)
    }

    on every 1ms {
        when Net::update_stage(stream) {
            Open -> none
            _ -> ret
        }

        now = wrap(Linux::time_now() / 1_000_000, u32)

        when is_greeted {
            true -> none
            false -> is_greeted = MQTT::begin(client, MQTT::make_card("rover"), now)
        }

        var bytes: Bounded<u8, 512> = Bounded()
        _ = Net::read(stream, bytes)

        for byte in bytes {
            when MQTT::receive(client, byte, now) {
                Message -> {
                    Linux::write_bytes(out, client.reader.body)
                    Linux::write(out, 0x0A)
                }
                _ -> none
            }
        }

        var line: Bounded<u8, 256> = Bounded()

        when Net::is_free(stream) and MQTT::transmit(client, now, line) {
            true -> {
                _ = Net::write(stream, line)
            }
            false -> none
        }

        when MQTT::is_lost(client, now) {
            true -> Net::close(stream)
            false -> none
        }
    }
}
```

The client keeps up to 40 messages until the broker has them. When the line is cut, `on every 1s` opens it again, and what wasn't confirmed goes out once more. So an `AtLeastOnce` message arrives, and it may come twice. With 40 waiting, `publish` gives `Full` and keeps no more. This program ignores that, so it loses reports when the line is down for more than 40 seconds. Put a [command](#commands-that-run-once) inside it when it must act only once.

`Net` is for Linux. On a board, give `MQTT` the bytes of a serial port or the USB cable. The topic is in `client.reader.topic`. MQTT keeps nothing secret, so seal what others may not read.

## A web server on a board

`HTTP` turns a question from a browser into an answer:

```ves
use Alph::HTTP

answer(question: HTTP::Question<64>) = Bounded<u8, 1024> {
    var page: Bounded<u8, 1024> = Bounded()

    _ = when question.path == "/" {
        true -> HTTP::answer(page, question, Fine, "text/html", "<h1>Hello from a board</h1>")
        false -> HTTP::answer(page, question, NotFound, "text/plain", "no such page")
    }

    page
}
```

`HTTP::WebServer` does the rest for up to 32 visitors at once. It lets them in, gives your program each question once and sends the answers. `TCP` carries the bytes, and your program gives them to a network card, a serial line or a USB cable.

One of our examples is a web server for a RISC-V machine with no operating system. It drives the network card itself and takes 26,160 bytes. We asked it for its page in the emulator QEMU, and it answered.

A web page of a board has no TLS, so one that switches something belongs on a line you trust. WiFi doesn't work yet either.

## Ask a server over TLS

`TLS` is a client for TLS 1.3. Your program can ask a web server for a page or report to an MQTT broker with it. Nobody outside of this project has checked it yet, and it checks less than a browser does:

- It knows a server by its public key, which your program holds. When the server gets another key, your program needs the new one.
- It reads no certificate, so it can't tell you that a certificate is over or belongs to another name.
- It has no part for a server, so a board can't offer a page over TLS.

It takes 808 bytes of memory beside its buffer. In our tests it talked to OpenSSL and GnuTLS, with a million bytes in each direction.

## Firewall rules

`Router` asks a function of yours about each new conversation. This one lets the home call out and nobody call in:

```ves
use Alph::Router

inside: u8 = 0

outside: u8 = 1

rules(wish: Router::Wish) = Router::Verdict {
    when wish.from_side {
        ^inside -> Pass
        _ -> Ignore
    }
}

from_outside(port: u16) = Router::Wish {
    Router::Wish {
        from_side = outside,
        to_side = inside,
        protocol = 6,
        from = [0, 0, 0, 0],
        to = [0, 0, 0, 0],
        to_port = port,
    }
}

check for every port: u16 { rules(from_outside(port)) != Pass }
```

The last line tries all 65,536 TCP ports from one address outside. Let one of them in, and the build stops.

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

`Once::ask` takes a function that stores the ledger, and no command starts before that has worked. [Best features](best.html#commands-that-run-once) has a program.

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

check Plan::find_worst_load(plan, 3, 1) <= 100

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
- `MQTT` sent 57,000 messages and got 48,000 while we cut the line 12,000 times. Every message arrived, in order. Both of our test brokers are small ones, and we haven't tried Mosquitto yet.
- `TCP` moved 2,100 streams between two boards over a line that damaged, lost, doubled or swapped a fifth of the packets. All of them arrived whole.

None of it has run on a physical board.
