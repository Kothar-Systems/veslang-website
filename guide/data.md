# Lists and text
> Queues, sorting, maps, sets and lines of text, each with a size you set.

None of these needs a `use` line, and none takes more memory while the program runs. The number in the type is the room it has from the start. A queue, a map and a set are all `Bounded` lists. So `length`, `each`, `find` and patterns work on them too.

The `check` lines below run in the build.

## Queue

What came first leaves first:

```ves
type Order: choice -> u8 {
    Stop
    Run: u16
}

first_speed() = u16 {
    var orders: Bounded<Order, 4> = Bounded()
    _ = Queue::push(orders, Run(400))
    _ = Queue::push(orders, Stop)

    when Queue::pop(orders) {
        Some(Run(speed)) -> speed
        Some(Stop) -> 0
        Nothing -> 0
    }
}

check first_speed() == 400
```

`push` gives `false` when the queue is full, and you have to take that answer or write `_ =`. `push_latest` always finds room, since it drops the oldest item. `when orders { [next, ..] -> ... }` looks at the next item and leaves it there.

## Sorting

You say which of two items goes in front:

```ves
type Reading: record {
    sensor: u8
    level: u16
}

readings: [Reading; 3] = [
    Reading { sensor = 1, level = 300 },
    Reading { sensor = 2, level = 950 },
    Reading { sensor = 3, level = 410 },
]

highest() = u8 {
    var list: [Reading; 3] = readings
    List::sort(list, (one, two) -> one.level > two.level)

    list[0].sensor
}

check highest() == 2
```

`List` also has `reverse` and `join`. `place_in` finds a place in a sorted list by halving it, and `around` gives the two items beside that place, such as the two points of a calibration table.

## Map

A map finds a value by its key. Here the key is the number of a sensor:

```ves
level_of(sensor: u8) = u16 {
    var levels: Bounded<(u8, u16), 8> = Bounded()
    _ = Map::put(levels, 3, 400)
    _ = Map::put(levels, 7, 250)
    _ = Map::put(levels, 3, 410)

    when Map::find(levels, sensor) {
        Some(level) -> level
        Nothing -> 0
    }
}

check level_of(3) == 410
check level_of(5) == 0
```

A map is a list of pairs, so `find(levels, ((_, level)) -> level > 400)` looks for a value in place of a key.

A missing key gives `Nothing`. Leave that row out, and the build stops with [V0302](errors.html#V0302).

## Set

A set holds each item once. This one tells whether a ticket is new:

```ves
is_new(change seen: Bounded<u32, 16>, ticket: u32) = bool {
    when Set::has(seen, ticket) {
        true -> false
        false -> Set::add(seen, ticket)
    }
}
```

A map and a set look at one item after the other. On a Cortex-M4 that takes about 20 cycles for each number, so they suit some dozens of items.

## Text

A line of text is a `Bounded` list of bytes. This reads an order from the console, such as `set speed 400`:

```ves
type Speed: u16 ? 0..4000

type Command: choice -> u8 {
    Halt
    Drive: Speed
}

command_in(line: Bounded<u8, 64>) = Maybe<Command> {
    when (Text::starts_with(line, "stop"), Text::starts_with(line, "set speed")) {
        (true, _) -> Some(Halt)
        (false, true) -> when Text::read_number(line, 2) {
            Some(speed) if speed >= 0 and speed <= 4000 -> Some(Drive(speed))
            _ -> Nothing
        }
        (false, false) -> Nothing
    }
}
```

The speed goes in only behind the test for 0 to 4000. Leave the test out, and the build stops.

This writes the answer:

```ves
answer(speed: Speed, millivolts: i64) = Bounded<u8, 64> {
    var line: Bounded<u8, 64> = Bounded()
    Text::add(line, "speed ")
    Text::add_number(line, speed)
    Text::add(line, ", battery ")
    Text::add_decimal(line, millivolts, 3)
    Text::add(line, " V")

    line
}

check answer(400, 3712) == "speed 400, battery 3.712 V"
```

What doesn't fit into a line is cut. `Text::is_full` says whether that can have happened. `Text::receive` collects the bytes of a serial port and says when a line has ended.

## Patterns in text

`Pattern` takes a regular expression and says whether text has that form. This one knows the versions of a program:

```ves
use Pattern

form: [u8; 26] = "v[0-9]+\\.[0-9]+(-rc[0-9])?"

size: usize = Pattern::count_cells(form)

version: Pattern::Table<size> = Pattern::make(form)

check Pattern::fits(version, "v2.14-rc1")
check not Pattern::fits(version, "v2.")
```

The build turns the expression into a table, so a wrong one stops the build, and the board holds no code that reads expressions. This table takes 201 bytes of flash. `fits` reads each byte once, whatever the expression says.

`Pattern::find` gives the first part of a text that fits. For bytes that come one at a time, `Pattern::follow` needs one byte of memory and no buffer. An expression can't hold a count such as `a{3}`, and it needs no `^` or `$`, since `fits` looks at the whole text.
