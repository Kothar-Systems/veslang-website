# First mistakes
> The messages you'll meet in your first week, and what to write.

## Lines the compiler can't read

| You wrote | It says | Write |
|---|---|---|
| `f(count: u8 ? 0..4)` | expected a comma or ), found ? | `type Count: u8 ? 0..4` first, then `count: Count`. Only a field of a record takes a rule in place. |
| `if a > 4 { ... }` | expected a value, found if | `when`, which is the only [branch](branching.html). |
| `return a` | expected the end of the line, found a | `ret a`, or `a` alone as the last line. |
| `// a comment` | expected a declaration, found / | There are no comments. Text for a reader goes in a [documentation block](modules.html). |
| `[0; 64]` | expected a comma or ], found ; | `map(0..63, (_) -> 0)` |
| `collect(a: u8)` | collect is a keyword and can't be a name | Another name. [Keywords](keywords.html) has the list. |
| `Some(byte) -> _ = put(byte)` | expected a value, found _ | Braces around it: `Some(byte) -> { _ = put(byte) }`, on three lines. |
| `(place) -> words[place] = 0` | expected a comma or ), found = | A `for`. A function argument holds one expression and no assignment. |
| a line that ends in `and` | expected a value, found the end of the line | Parentheses around the whole condition. |
| `$ {` at the start of a line | expected a declaration, found $ | `$ {` on the line where the body ends. |

## Numbers

| You wrote | It says | Write |
|---|---|---|
| `f(a: u16) = u8 -> a` | a may not fit in u8 | `clamp(a, u8)` to stop at the end, `wrap(a, u8)` to keep the low bits, or a `when` that splits the range. |
| `later - earlier` with two counters that wrap | later - earlier may not fit in i16 | `bits(later -% earlier, i16)`. The help line offers `clamp`, and that gives the wrong answer here. |
| `error = wanted - speed` with two ranged types | wanted - speed has no type of its own | `error: i32 = wanted - speed` |
| `min(a, b)` | min takes 1 arguments, and is given 2 | `min([a, b])` |

A condition with `and` doesn't narrow the second value. This sum can't be shown to fit:

```ves stop=V0501:3
longer(down: bool, held: u8) = u8 {
    when down and held < 200 {
        true -> held + 60
        false -> 0
    }
}
```

Match both values at once, and it can:

```ves
longer(down: bool, held: u8) = u8 {
    when (down, held) {
        (true, 0..195) -> held + 60
        _ -> 0
    }
}
```

## Values and names

| You wrote | It says | Write |
|---|---|---|
| `counted = counted +% hits`, then `hits = 0`, with `hits` atomic | hits is read and written here, and a change by another reaction between is lost | `counted = counted +% Atomic::swap(hits, 0)` |
| `x = a`, then `x = x +% 1` | x is fixed, so it can't be assigned | `var x = a` |
| `Led(a: u8)` | Led starts with a capital letter, and this name takes a small one | `led`. Types, cases, reactors and modules take the capital. |

## While it runs

- `Log::info("{held}")` takes a name or a field between the braces. For a sum, give it a name first.
- A `bool` comes out of the log as 1 or 0.
- `on every 5ms` still wakes the chip every millisecond.
