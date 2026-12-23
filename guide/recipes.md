# Everyday code
> Queues, sorting, text, commands, control loops and dates, ready to copy.

The standard library doesn't have these yet, so here they are. Each one builds, and its `check` lines test it every time you build.

## A queue

This one holds any type and any number of items. When it's full, `push` gives `false` and the queue stays as it was. The rule at the end of the type says that the numbers in it always fit, and the build proves it for every size.

```ves
type Queue<T, size: usize>: record {
    items: [T; size]
    first: usize
    count: usize
} ? first < size and count <= size

push(change queue: Queue<T, size>, item: T) = bool {
    when queue.count < size {
        true -> {
            queue.items[(queue.first + queue.count) % size] = item
            queue.count = queue.count + 1
            true
        }
        false -> false
    }
}

pop(change queue: Queue<T, size>) = Maybe<T> {
    when queue.count {
        0 -> Nothing
        _ -> {
            item = queue.items[queue.first]
            queue.first = (queue.first + 1) % size
            queue.count = queue.count - 1
            Some(item)
        }
    }
}

empty: Queue<u16, 8> = Queue { items = map(0..7, (_) -> 0), first = 0, count = 0 }

works() = bool {
    var queue = empty
    _ = push(queue, 5)
    _ = push(queue, 6)
    when pop(queue) {
        Some(5) -> queue.count == 1
        _ -> false
    }
}

check works()
```

## Sorting

It sorts a list where it lies. That suits short lists, since the work grows with the square of the length.

```ves
sort(change list: [u16; size]) = none {
    for end in 1..(size - 1) {
        for back in 1..end {
            at: usize = end - back + 1
            when list[at] < list[at - 1] {
                true -> {
                    low = list[at]
                    list[at] = list[at - 1]
                    list[at - 1] = low
                }
                false -> none
            }
        }
    }
}

sorted() = bool {
    var list: [u16; 8] = [5, 3, 9, 1, 7, 2, 8, 4]
    sort(list)
    list == [1, 2, 3, 4, 5, 7, 8, 9]
}

check sorted()
```

## A line of text with a number in it

`Log` takes numbers in braces. For a serial port or a display, put the line together yourself. What doesn't fit is left out.

```ves
use Text::NumberText

add(change line: Bounded<u8, 64>, text: [u8; ..64]) = none {
    for letter in text {
        when length(line) < 64 {
            true -> Bounded::append(line, letter)
            false -> none
        }
    }
}

speed_line(speed: u16) = Bounded<u8, 64> {
    var line: Bounded<u8, 64> = Bounded()
    add(line, "speed ")
    add(line, NumberText::from_u64(speed))
    line
}

check speed_line(120) == "speed 120"
```

Send it with `UART::send_text(uart, speed_line(speed))`.

## Reading a command

`last_number` starts again at every letter, so it gives the last number in the line. A number that's too large stops at the end of `u32`.

```ves
last_number(line: [u8; ..64]) = u32 {
    for letter in line, reduce so_far: u32 = 0 {
        when letter {
            0x30..0x39 -> (so_far *| 10) +| (letter - 0x30)
            _ -> 0
        }
    }
}

starts_with(line: [u8; ..64], head: [u8; ..16]) = bool {
    when length(line) < length(head) {
        true -> ret false
        false -> none
    }

    all(enumerate(head), ((at, letter)) -> line[at] == letter)
}

check last_number("set speed 40") == 40
check starts_with("set speed 40", "set speed ")
check not starts_with("set", "set speed ")
```

Bytes from a wire are [untrusted](outside-data.html#untrusted-values), so check them before you hand them over.

## A control loop

This is a PID controller in whole numbers. It takes the speed you want and the speed you measure, and gives the power. The check plays 200 rounds with a simple motor and asks that it ends within 5 percent.

```ves
type Level: i32 ? -32_768..32_767

type Loop: record of Level {
    sum
    before
}

drive(change loop: Loop, wanted: Level, measured: Level) = Level {
    error: Level = clamp(wanted - measured, Level)
    slope: i32 = error - loop.before
    loop.sum = clamp(loop.sum + error, Level)
    loop.before = error
    clamp(((error * 40) + (loop.sum * 3) + (slope * 10)) / 16, Level)
}

settles() = bool {
    var loop: Loop = Loop { sum = 0, before = 0 }
    var speed: Level = 0
    for _ in 1..200 {
        power = drive(loop, 1000, speed)
        speed = clamp(speed + ((power - speed) / 8), Level)
    }

    speed > 950 and speed < 1050
}

check settles()
```

The three factors 40, 3 and 10 are only an example. Yours depend on the motor. [A motor loop](program-motor.html) has one with a ramp and a stall check.

## Smoothing a reading

Each new reading moves the value an eighth of the way:

```ves
type Level: i32 ? -32_768..32_767

smooth(before: Level, reading: Level) = Level {
    clamp(before + ((reading - before) / 8), Level)
}

check smooth(0, 800) == 100
```

## A date from seconds

It takes the seconds since 1 January 1970, as many clocks count them. We compared the sum with Python's calendar for every day up to the end of 2099.

```ves
type Month: u8 ? 1..12
type Day: u8 ? 1..31

type Date: record {
    year: u16
    month: Month
    day: Day
}

type Seconds: u64 ? 0..4_102_444_799

date_of(seconds: Seconds) = Date {
    days: u32 = (seconds / 86_400) + 719_468
    era: u32 = days / 146_097
    day: u32 = days % 146_097
    year: u32 = (day - (day / 1460) + (day / 36_524) - (day / 146_096)) / 365
    in_year: u32 = clamp(day - ((365 * year) + (year / 4) - (year / 100)), u32)
    turn: u32 = ((5 * in_year) + 2) / 153
    late: u32 = turn / 10
    Date {
        year = clamp(year + (era * 400) + late, u16),
        month = clamp((turn + 2) % 12 + 1, Month),
        day = clamp(in_year - (((153 * turn) + 2) / 5) + 1, Day),
    }
}

check date_of(1_798_014_000) == Date { year = 2026, month = 12, day = 23 }
check date_of(951_782_400) == Date { year = 2000, month = 2, day = 29 }
check date_of(0) == Date { year = 1970, month = 1, day = 1 }
```

