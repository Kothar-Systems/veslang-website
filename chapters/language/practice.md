# Practice
> Twelve small programs. Look at each and say if it builds, then open the answer.

They need only the chapters before this one.

## A speed that goes up

```ves ask stop=V0213:2
speed_up(speed: u16) = u16 {
    speed = speed +| 10

    speed
}
```

```answer
`speed` is a plain parameter, and those are only read. Write `speed +| 10` as the last line, and it builds.
```

## The mean of two bytes

```ves ask
average(one: u8, two: u8) = u8 -> (one + two) / 2
```

```answer
The sum of two `u8` lies in 0..510. The build keeps all of it, and half of that fits a `u8` again.
```

## The middle of two numbers

```ves ask stop=V0501:1
middle(low: u32, high: u32) = u32 -> low + ((high - low) / 2)
```

```answer
Nothing says that `high` is at least `low`. If it's smaller, the difference is below 0. A rule such as `? low <= high` in front of the arrow settles it.
```

## A brighter light

```ves ask stop=V0501:3
type Percent: u8 ? 0..100

brighter(level: Percent) = Percent -> level + 10
```

```answer
100 and 10 more is 110. `level +| 10` stops at 100, and `+%` would go round to 9.
```

## Three gears

```ves ask stop=V0302:2
gear(speed: u8) = u8 {
    when speed {
        0..99 -> 1
        100..199 -> 2
        201..255 -> 3
    }
}
```

```answer
Nobody said what happens at 200. The build names the number.
```

## A lucky number

```ves ask
is_lucky(number: u8) = bool {
    when number {
        _ -> false
        7 -> true
    }
}
```

```answer
The order of rows means nothing. `_` takes what no other row takes, wherever it stands.
```

## A press and a clock

```ves ask
reactor Counter {
    var count: u32 = 0
    input presses: bool

    on input presses(is_long) {
        count = count +% 1
    }

    on every 1s {
        Log::info("{count}")
        count = 0
    }
}
```

```answer
Two reactions change `count`, and no lock is needed. The reactions of one reactor never run at the same time.
```

## Two reactors, one light

```ves ask stop=V1503:10
reactor Heartbeat {
    owns led: Pin = Board::led

    on every 1s {
        GPIO::toggle(led)
    }
}

reactor Alarm {
    owns led: Pin = Board::led

    on every 100ms {
        GPIO::toggle(led)
    }
}
```

```answer
A pin has one owner. Let `Alarm` send a message to `Heartbeat` through a port.
```

## A wait

```ves ask stop=V0110:2
wait_for_byte(port: USART in On) = none {
    wait port.status.received
}
```

```answer
Every wait on hardware has a limit. `when wait port.status.received within 200 cycles` has a row for `Done` and one for `Late`.
```

## The first byte

```ves ask stop=V0901:1
first_byte(change port: USART in On) = u8 -> validate(port.data)
```

```answer
The byte may not be there yet. The layout of the port says that `data` is read after `status.received`.
```

## Time to arrival

```ves ask stop=V0610:6
unit m
unit s

type Speed: fixed32 of m per s ? 0.1..100.0

time_left(way: fixed32 of m, speed: Speed) = fixed32 of m -> way / speed
```

```answer
Metres divided by metres per second are seconds. The result has to be `fixed32 of s`.
```

## A search

```ves ask stop=V0510:1
find_first(list: [u8; ..8]) = u8 -> find(list, (one) -> one > 100)
```

```answer
There may be no such item, so `find` gives a `Maybe<u8>`. A `when` with rows for `Some(value)` and `Nothing` takes it apart.
```
