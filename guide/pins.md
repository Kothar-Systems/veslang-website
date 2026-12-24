# Pins, pulses and buses
> Pulses for a servo, a wire that two devices drive, and a bus that frees itself.

## Pulses

`PWM` takes times, so nobody works out a divider. This turns a servo on GP0 of a Pico 2 from one end to the other. The pulse lasts 1 to 2 ms, once every 20 ms.

```ves project=servo file=programs/servo/main.ves title=src/main.ves
```

`angle +% 1` goes round the range of `Degrees`, so -90 comes after 90.

A pulse that is longer than its period stops the build. This one is for the Feather:

```ves stop=V0413:9
steering: PWM = pwm1 $ {
    pins pa8
}

reactor Steering {
    owns servo: PWM = steering

    on every 20ms {
        PWM::set_pulse(servo, 20ms, 21ms)
    }
}
```

A timer counts in steps, so not every time comes out exactly. `PWM::pulse_reached(20ms, 1500us)` says how long the pulse gets.

## A wire that two devices drive

Some sensors answer on the wire on which they were asked. If both sides drive it at once, one of them can break. Two claims on a pin deal with that:

| Claim | What it does |
|---|---|
| `open_drain` | The pin pulls the wire low or lets it go, and never drives it high. 1-Wire and a DHT22 work that way. The wire needs a resistor to the supply. |
| `two_way` | The pin listens until `GPIO::drive` takes it, and listens again after `GPIO::listen`. |

This asks on GP15 and looks for an answer a millisecond later:

```ves project=wire file=programs/wire/main.ves title=src/main.ves
```

While the program drives the wire, the name `data` is gone, so nothing can read the answer too early:

```ves stop=V0521:10
data_line: Pin = pb5 $ {
    two_way
}

reactor Bus {
    owns data: Pin = data_line

    on every 1ms {
        wire = GPIO::drive(data, false)
        is_there = not GPIO::read(data)
        data = GPIO::listen(wire)
        Log::info("a device answers: {is_there}")
    }
}
```

A pin with either claim listens at boot and after a fault.

## A bus that frees itself

When a board restarts in the middle of a byte, an I2C sensor can go on holding the data line low. Then no device on the bus can talk. `I2C::start` frees the bus with up to nine pulses of the clock and a stop.

| Call | What it does |
|---|---|
| `I2C::free_lines(bus)` | Frees the bus later on, and says whether both lines are high again. |
| `I2C::set_longest_wait(bus, 5ms)` | Sets how long a device may hold the clock line. It's 20 ms at first. |
| `SPI::set_speed(bus, 400_000)` | Sets the fastest speed that is not above 400,000 bits a second. A bus starts at 1 MHz. |
| `SPI::set_mode(bus, 1)` | Sets one of the modes 0 to 3. The data sheet of a device names the one it needs. |

[Chip calls](calls-chips.html) has all of them for both boards. They've run in simulators, and nobody has tried them on a physical board yet.
