# Reading Ves
> The brackets, the signs and the rules that surprise people who know other languages.

## Brackets

| Bracket | What it holds | Example |
|---|---|---|
| `( )` | A fixed group. Each part has a type of its own. | `(1, true)` |
| `[ ]` | A list. All items have one type. | `[1, 2, 3]` |
| `{ }` | A record, by the names of its fields. It also holds a body. | `Point { x = 3, y = 4 }` |
| `< >` | Types and sizes, and nothing else. | `Bounded<u8, 16>` |

`{ }` stands for a body when it follows a function, a `when`, a `for` or a reaction. After the name of a type it makes a record.

## Taking a value apart

Put the same brackets on the left of `=`, and the parts get names:

```ves
type Point: record {
    x: i16
    y: i16
}

sum_of(pair: (u8, u8), list: [u8; 3], point: Point) = i32 {
    (first, second) = pair
    [head, ..rest] = list
    Point { x, y } = point

    first + second + head + length(rest) + x + y
}

check sum_of((1, 2), [3, 0, 0], Point { x = 10, y = 20 }) == 38
```

This works only when the pattern always fits. A number in it may not fit, so the build stops:

```ves stop=V0306:2
second_of(pair: (u8, u8)) = u8 {
    (1, x) = pair

    x
}
```

A pattern that may not fit belongs in a `when`, which says what happens otherwise:

```ves
second_or_zero(pair: (u8, u8)) = u8 {
    when pair {
        (1, x) -> x
        _ -> 0
    }
}

check second_or_zero((1, 9)) == 9
check second_or_zero((2, 9)) == 0
```

`< >` never stands in a pattern. A pattern looks at values, and types are settled before the program runs.

## Signs

| You see | It means |
|---|---|
| `f(x: u8) = u16` | A function. There's no keyword for one. The type after `=` is its result. |
| `->` | A body of one line, or the result of a row in a `when`. |
| `type Speed: u16 ? 0..4000` | `?` starts a rule that must hold. |
| `= u16 ! 0..100` | `!` starts a promise about the result. |
| `$ { ... }` | How the thing above is built and placed, such as its region, its priority or its limits. |
| `+%` | Adds and wraps around at the end of the type. |
| `+\|` | Adds and stops at the end of the type. |
| `_ = f()` | Runs `f` and drops its result on purpose. |
| `_ ->` | The row for everything else. |
| `^limit` | In a row, the value that `limit` already has. |
| `..rest` | The rest of a list. |
| `Board::led` | `led` from the module `Board`. |
| `~name` | In a generator, the code or name that `name` holds. |

## Results of functions

A function has no `return`. Its last line is what it gives back. `ret` leaves early:

```ves
level_of(raw: u8) = u8 {
    when raw {
        0 -> ret 5
        _ -> none
    }

    raw
}

check level_of(0) == 5
check level_of(3) == 3
```

`none` means "no value". As a type it says that a function gives nothing back, and in a row it says that nothing happens.

## Names in patterns

A name with a small letter gives a name to whatever comes. To compare with a value you have, put `^` in front:

```ves
limit: u8 = 10

is_limit(level: u8) = bool {
    when level {
        ^limit -> true
        _ -> false
    }
}

check is_limit(10)
check not is_limit(3)
```

Leave out the `^` and the build stops with [V0202](errors.html#V0202), since `limit` is taken. Types and cases start with a capital letter, so `Idle ->` always means the case.

## Order of rows

A `switch` in C or a `match` in Rust goes from top to bottom, and the first row that fits wins. In Ves two rows that fit the same value stop the build:

```ves stop=V0301:4
is_known(steps: u8, code: u16) = bool {
    when (steps, code) {
        (20, 4034) -> true
        (20, _) -> false
        _ -> false
    }
}
```

Only a row made of `_` or of names alone takes what the others leave. So look at one thing first, and then at the next:

```ves
is_expected(steps: u8, code: u16) = bool {
    when steps {
        20 -> when code {
            4034 -> true
            _ -> false
        }
        _ -> false
    }
}

check is_expected(20, 4034)
check not is_expected(20, 1)
```

You can move the rows around and the program stays the same.

## Ends of a range

`0..9` is ten numbers, and 9 is one of them. In Rust and Python the end is left out.

```ves
is_digit(value: u8) = bool {
    when value {
        0..9 -> true
        _ -> false
    }
}

check is_digit(9)
check not is_digit(10)
```

## Types of sums

The build works out how large a sum can get. It doesn't guess where you want to keep it, so you say so:

```ves stop=V0506:2
add(first: u8, second: u8) = u16 {
    total = first + second

    total
}
```

With `total: u16` it builds, and `add(200, 100)` is 300.

## Dropped results

A result that nobody uses stops the build, and so does a name that nobody reads ([V0214](errors.html#V0214)):

```ves stop=V0215:3
twice(level: u8) = u16 -> level * 2

run() = none -> twice(4)
```

## Lists as values

`=` copies a list. A change to the copy leaves the first one alone:

```ves
first_after_change() = u8 {
    first: [u8; 2] = [1, 2]
    var second = first
    second[0] = 9

    first[0]
}

check first_after_change() == 1
```

A function that changes what you hand it says `change` before the name, and you see it in its first line.

## Generators

Ves has no macros that paste text, as `#define` does in C. A generator does that job. It is a function that gives back code, and the build checks what it wrote like any other code. This one writes a function that logs every field of a record:

```ves
type Reading: record {
    warmth: i32
    pressure: u32
}

make_dump(function_name: name, shape: type) = code {
    quote {
        ~function_name(value: ~shape) = none {
            ~(map(fields(shape), (field) -> quote { Log::info("~field = {value.~field}") }))
        }
    }
}

~make_dump(dump_reading, Reading)
```

- `quote { }` holds code and doesn't run it.
- `~` puts something into that code: the name `dump_reading`, the type `Reading`, or a field.
- `fields(shape)` is the list of the record's fields, so `map` writes one line for each.
- The last line runs the generator during the build.

This is what it writes. You find it in `build/gen`:

```ves shown title=build/gen/part_1.ves
dump_reading(value: Reading) = none {
    Log::info("warmth = {value.warmth}")
    Log::info("pressure = {value.pressure}")
}
```

Add a field to `Reading`, and the next build logs it too. [Build time](build-time.html) has more.

## Syntax from other languages

| You may look for | In Ves |
|---|---|
| `if` and `else` | `when`, with a row for `true` and one for `false`. |
| `while` | `for` with a limit, or `wait` for hardware. |
| `break` | `ret`, which leaves the function, or `find` for the first item that fits. |
| `fn largest<T>` | `largest(first: T, second: T) = T`. A type of one capital letter stands for any type. |
| Traits and classes | None. Pass a function, or write a [generator](#generators). |
| A closure | `(level) -> level + step`. It may use any name around it, and it can't be stored. |
| `?` after a call in Rust | A `when` with a row for `Bad(fault)`. |
| `async` and tasks | [Reactors](reactors.html). `on` says what a reaction waits for. |
| `#define` and macros | A named value, a function, or a [generator](#generators). |
| `null` | `Maybe<T>`, which is `Some(value)` or `Nothing`. |
| `//` comments | A [documentation block](modules.html) above the item. |
| `0b1010` | `0xA` |
| `x += 1` | `x = x +% 1` or `x = x +\| 1`, so the reader sees what happens at the end. |
| `pair.0` | `(first, second) = pair` |
| `1 < x < 5` | `1 < x and x < 5` |
