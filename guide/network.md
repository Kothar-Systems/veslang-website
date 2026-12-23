# Networks
> Network cards, TCP, MQTT, a web server on a board, TLS and a firewall.

These modules need no operating system. A program holds only the ones it calls.

| Module | What it does |
|---|---|
| `Net::Card::W5500` | Joins a board to a network cable, over SPI and a W5500 chip. |
| `Net::Card::ESPHosted` | Joins a board to WiFi, through an ESP32 beside it. |
| `Net::Card::VirtIO`, `Net::Card::NCM` | Drive the network card of a virtual machine, or make a board a network card on a USB cable. |
| `Net::Ethernet`, `Net::IP` | Find the other computers on a cable, and answer pings. |
| `Net::TCP`, `Net::UDP` | Carry bytes to any computer. |
| `Net::DHCP` | Gets an address for a board, or gives them out. |
| `Net::DNS` | Finds the address behind a name such as `example.com`. |
| `Net::SNTP` | Gets the time of day from a server. |
| `Net::Router` | Sends packets from one cable to another, with a firewall. |
| `MQTT` | Talks to an MQTT broker over any line of bytes: TCP, a modem on a serial port or a USB cable. |
| `HTTP` | Reads what a browser asks and writes the answer. `HTTP::WebServer` looks after several visitors at once. |
| `TLS` | Asks a server over a sealed connection. |
| `Linux::Sockets` | Opens TCP connections on Linux, in both directions. |

The modules under `Net::Card` drive a card, and `Linux::Sockets` calls Linux. The others touch no device and no clock: your reactor gives them bytes and the time. So the same code runs on a board and in a test on your computer.

## Answer pings with no operating system

This program starts on a bare RISC-V machine of 32 bits, drives its network card and answers pings. It takes 9,962 bytes. In the emulator QEMU we sent it 200 pings, and it answered all of them.

```ves project=pings file=programs/pings/main.ves lines=1-37 title=src/main.ves
```

Once a millisecond it looks for a frame. A frame may ask which card has this address, or it holds a packet:

```ves project=pings file=programs/pings/main.ves lines=39-83 title=src/main.ves
```

The card writes frames into memory by itself, so it gets a region that nothing else uses:

```ves project=pings file=programs/pings/build.ves title=build.ves
```

## Cable and WiFi

A Pico 2 has no socket for a network cable and no radio, so a second chip lends it one:

- A W5500 joins it to a cable over SPI. The driver lets it pass on whole frames, so TCP and everything above it runs in Ves.
- An ESP32 joins it to WiFi over a serial port. It runs ESP-Hosted 3, a program by Espressif. A W5500 or an ESP32 that hangs gets started again.

Your WiFi password goes over the wires between the two chips as it is. WiFi seals what goes through the air, and only [TLS](#ask-a-server-over-tls) or [Seal](alph.html#sealed-messages) seals the rest of the way.

Both ran on the simulated Pico 2 with a model of the other chip, and nobody has tried them with parts yet.

## MQTT

This program joins a broker, says every second that the rover is driving, and prints the orders that come:

```ves title=src/main.ves
use MQTT
use Linux::Sockets

broker: Sockets::Address = Sockets::Address { host = [127, 0, 0, 1], port = 1883 }

var client_memory: MQTT::Client<256, 40> $ {
    zeroed
}

var stream_memory: Sockets::Stream<256> $ {
    zeroed
}

reactor Main {
    owns out: Stdout = stdout
    owns client: MQTT::Client<256, 40> = client_memory
    owns stream: Sockets::Stream<256> = stream_memory
    var is_greeted: bool = false

    on start {
        MQTT::open(client, 20)
        _ = MQTT::subscribe(client, "rover/orders", AtLeastOnce)
        Sockets::clear(stream)
    }

    on every 1s {
        when Sockets::update_stage(stream) {
            Closed -> {
                is_greeted = false
                Sockets::open(stream, broker)
            }
            _ -> none
        }

        _ = MQTT::publish(client, "rover/state", "driving", AtLeastOnce, false)
    }

    on every 1ms {
        when Sockets::update_stage(stream) {
            Open -> none
            _ -> ret
        }

        now = wrap(Linux::time_now() / 1_000_000, u32)

        when is_greeted {
            true -> none
            false -> is_greeted = MQTT::begin(client, MQTT::make_card("rover"), now)
        }

        var bytes: Bounded<u8, 512> = Bounded()
        _ = Sockets::read(stream, bytes)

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

        when Sockets::is_free(stream) and MQTT::transmit(client, now, line) {
            true -> {
                _ = Sockets::write(stream, line)
            }
            false -> none
        }

        when MQTT::is_lost(client, now) {
            true -> Sockets::close(stream)
            false -> none
        }
    }
}
```

The client keeps up to 40 messages until the broker has them. When the line is cut, `on every 1s` opens it again, and what wasn't confirmed goes out once more. So an `AtLeastOnce` message arrives, and it may come twice. With 40 waiting, `publish` gives `Full` and keeps no more. This program ignores that, so it loses reports when the line is down for more than 40 seconds. Put a [command](alph.html#commands-that-run-once) inside it when it must act only once.

`Linux::Sockets` is for Linux. On a board, give `MQTT` the bytes of `Net::TCP`, a serial port or the USB cable. The topic is in `client.reader.topic`. MQTT keeps nothing secret, so [seal](alph.html#sealed-messages) what others may not read.

## A web server on a board

`HTTP` turns a question from a browser into an answer:

```ves
use HTTP

answer(question: HTTP::Question<64>) = Bounded<u8, 1024> {
    var page: Bounded<u8, 1024> = Bounded()

    _ = when question.path == "/" {
        true -> HTTP::answer(page, question, Fine, "text/html", "<h1>Hello from a board</h1>")
        false -> HTTP::answer(page, question, NotFound, "text/plain", "no such page")
    }

    page
}
```

`HTTP::WebServer` does the rest for up to 32 visitors at once. It lets them in, gives your program each question once and sends the answers. `Net::TCP` carries the bytes, and your program gives them to a network card, a serial line or a USB cable.

One of our examples is a web server for the same bare machine as above. It takes 25,168 bytes. We asked it for its page in the emulator QEMU, and it answered.

A web page of a board has no TLS, so one that switches something belongs on a line you trust.

## Ask a server over TLS

`TLS` is a client for TLS 1.3. Your program can ask a web server for a page or report to an MQTT broker with it. Nobody outside of this project has checked it yet, and it checks less than a browser does:

- It knows a server by its public key, which your program holds. When the server gets another key, your program needs the new one.
- It reads no certificate, so it can't tell you that a certificate is over or belongs to another name.
- It has no part for a server, so a board can't offer a page over TLS.

It takes 808 bytes of memory beside its buffer. In our tests it talked to OpenSSL and GnuTLS, with a million bytes in each direction.

## Firewall rules

`Net::Router` asks a function of yours about each new conversation. This one lets the home call out and nobody call in:

```ves
use Net::Router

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

## Tests

- `MQTT` sent 57,000 messages and got 48,000 while we cut the line 12,000 times. Every message arrived, in order. Both of our test brokers are small ones, and we haven't tried Mosquitto yet.
- `Net::TCP` moved 2,100 streams between two boards over a line that damaged, lost, doubled or swapped a fifth of the packets. All of them arrived whole.

None of it has run on a physical board.
