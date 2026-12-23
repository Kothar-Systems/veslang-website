# Control and time
> Smooth a reading, hold a speed, measure a pulse, turn seconds into a date, and read a satellite receiver.

Only the satellite receiver needs a `use` line.

## Filters

A sensor that jumps needs a filter. Each one starts at its first reading:

| Filter | What it does |
|---|---|
| `Filter::smooth` | Goes part of the way to each new reading. |
| `Filter::median` | Gives the middle one of the last readings, so a single wrong one drops out. |
| `Filter::mean` | Gives the mean of the last readings, of as many as there are until the list is full. |

```ves
without_spike() = u16 {
    var last: Bounded<u16, 3> = Bounded()
    _ = Filter::median(last, 501)
    _ = Filter::median(last, 4095)

    Filter::median(last, 503)
}

check without_spike() == 503
```

The type can carry a unit, and the filter keeps it.

## A control loop

`PID` holds a speed, a temperature or an angle. This motor loop runs 100 times a second:

```ves title=src/main.ves
type Speed: i32 ? -2_000..2_000

type Power: u16 ? 0..1000

pulses: PWM = pwm4 $ {
    pins pb6
}

wheel: Encoder = encoder3 $ {
    pins pc6, pc7
}

gains: PID::Gains = PID::Gains { proportional = 0.5, integral = 5.0, derivative = 0.0 }

wanted: Speed = 400

settles() = bool {
    var loop: PID::Loop<Power> = PID::start(gains, 10ms, Power::low, Power::high)
    var speed: Speed = 0

    for _ in 1..300 {
        power = PID::step(loop, wanted, speed)
        speed = clamp(speed + ((power - speed) / 8), Speed)
    }

    speed > 390 and speed < 410
}

check settles()

reactor Motor {
    owns motor: PWM = pulses
    owns encoder: Encoder = wheel
    var loop: PID::Loop<Power> = PID::start(gains, 10ms, Power::low, Power::high)
    var before: u16 = 0

    on start {
        encoder = Encoder::start(encoder)
        before = encoder.steps
        motor.compare = 0
    }

    on every 10ms {
        now = encoder.steps
        speed = clamp(Encoder::moved(before, now), Speed)
        before = now
        motor.compare = PID::step(loop, wanted, speed)
    }
}
```

`check settles()` runs the loop against a simple model of the motor for 300 steps, in the build. Change the gains so that it never settles, and there is no program.

The output never leaves 0 to 1000, the rule of `Power`. The loop calculates in whole numbers, so it gives the same result on every processor and needs no float unit. Call `PID::restart` after a pause, and `PID::tune` to change the gains while it runs.

## Measuring time

`Bare::time_now` gives the nanoseconds since the board started. The difference of two times is how long something took. A distance sensor that uses sound answers with a pulse, and its length is the distance:

```ves
echo_pin: Pin = pa1 $ {
    input
    interrupt echo_moves both
}

reactor Echo {
    owns echo: Pin = echo_pin
    var rose_at: u64 = 0

    on interrupt echo_moves {
        moment = Bare::time_now()

        when GPIO::read(echo) {
            true -> rose_at = moment
            false -> {
                microseconds: u32 = clamp((moment -% rose_at) / 1000, u32)
                Log::info("high for {microseconds} us")
            }
        }
    }
}
```

The Pico 2 counts whole microseconds. The reaction reads the time when it runs, so a more urgent one in front of it adds its own time. On Linux the call is `Linux::time_now`.

## Dates

`Date` turns seconds since 1970 into a date and back, for the years 1970 to 2099, in UTC:

```ves
landing: Date::Moment = Date::Moment {
    year = 2021,
    month = 2,
    day = 18,
    hour = 20,
    minute = 55,
    second = 0,
}

check Date::from_seconds(1_613_681_700) == landing
check Date::weekday(1_613_681_700) == Thursday
```

`Date::to_seconds` goes the other way. A day that its month doesn't have, such as 30 February, gives `Nothing`. A chip only counts from its start, so the first time has to come from a network, a satellite receiver, a clock chip or a person.

## Satellite receivers

A receiver for GPS, Galileo, GLONASS or BeiDou sends lines of text over a serial port. `NMEA` reads them byte by byte:

```ves
use NMEA
use NMEA::Place

read_place(sentence: [u8; ..120]) = Maybe<Place::Place> {
    var receiver: NMEA::Receiver = NMEA::make_empty()
    var last_place: Maybe<Place::Place> = Nothing

    for byte in sentence {
        when NMEA::receive(receiver, byte) {
            Moved(track) if track.is_measured -> last_place = track.place
            _ -> none
        }
    }

    last_place
}
```

A place is two whole numbers in ten millionths of a degree, which is about a centimetre. `481_173_000` is 48.1173 degrees north. The sentence also gives the time, the speed and the course, and another one the height.

Receivers send places that they've only guessed as well, so ask `is_measured` first. A damaged sentence comes back as `Damaged`.

So far a simulated Pico 2 has read such lines, and no receiver has been on the other end.
