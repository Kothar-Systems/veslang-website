# First mistakes
> The messages you'll meet in your first week, and what to write.

## Lines the compiler can't read

| You wrote | It says | Write |
|---|---|---|
| `f(count: u8 ? 0..4)` | expected a comma or ), found ? | `type Count: u8 ? 0..4` first, then `count: Count`. Only a field of a record takes a rule in place. |
| `if a > 4 { ... }` | expected a value, found if | `when a > 4 {`, with a row `true -> ...` and a row `false -> ...`, each on its own line. It is the only [branch](branching.html). |
| `return a` | expected the end of the line, found a | `ret a`, or `a` alone as the last line. |
| `// a comment` | Ves has no notes that start with // or /* | There are no comments. A note goes in the [documentation block](modules.html) above the function, or into a name: `errata_delay = 3`. |
| `[0; 64]` | expected a comma or ], found ; | `map(0..63, (_) -> 0)` |
| `collect(a: u8)` | collect is a keyword and can't be a name | Another name. [Keywords](keywords.html) has the list. |
| `Some(byte) -> _ = put(byte)` | a row that drops a result needs braces | Braces around it: `Some(byte) -> { _ = put(byte) }`, on three lines. |
| `(place) -> words[place] = 0` | expected a comma or ), found = | A `for`. A function argument holds one expression and no assignment. |
| a line that ends in `and` | expected a value, found the end of the line | Parentheses around the whole condition. |
| `$ {` at the start of a line | expected a declaration, found $ | `$ {` on the line where the body ends. |

## Numbers

| You wrote | It says | Write |
|---|---|---|
| `f(a: u16) = u8 -> a` | a may not fit in u8 | `clamp(a, u8)` to stop at the end, `wrap(a, u8)` to keep the low bits, or a `when` that splits the range. |
| `later - earlier` with two counters that wrap | later - earlier may not fit in i16 | `bits(later -% earlier, i16)`, or `wrap(later - earlier, i16)` from the help lines. `clamp` stands there too, and it gives the wrong answer here. |
| `error = wanted - speed` with two ranged types | wanted - speed has no type of its own | `error: i16 = wanted - speed` |
| `held + 60` in a `u8`, after `held < 200` | held + 60 may not fit in u8 | `held < 196`. The message gives the range: 199 + 60 is 259, and a `u8` stops at 255. |
| `count >= 0` for a `u8`, or `level > 100` for a range of 0..100 | count is always >= 0 | Leave it out. The type says it already. |
| `count % 256` for a `u8` | count % 256 changes nothing | Leave it out, or use a wider `count`. |

## Values and names

| You wrote | It says | Write |
|---|---|---|
| `counted = counted +% hits`, then `hits = 0`, with `hits` atomic | hits is read on line 13 and written here, and a change by another reaction between is lost | `counted = counted +% Atomic::swap(hits, 0)` |
| `x = a`, then `x = x +% 1` | x is fixed, so it can't be assigned | `var x = a` |
| `Led(a: u8)` | Led starts with a capital letter, and this name takes a small one | `led`. Types, cases, reactors and modules take the capital. |

## While it runs

- A reactor that prints its first line over and over is restarting after a fault.
- `ves run` prints the lines of `Log`, for a Linux program and for one in the emulator. On the Feather they go to a debugger that takes semihosting, such as OpenOCD.
- `Log::info("{held}")` takes a name or a field between the braces. For a sum, give it a name first.
- A `bool` comes out of the log as 1 or 0.
