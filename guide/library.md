# The standard library
> What comes with the compiler, and the names every program can reach.

It's written in Ves, and a program holds only the parts it uses. The library is still growing, so names can change until the first release. A name of a function leads to how you call it, and the pages under Every call in the contents have all of them.

@@library@@

## Types with no module

| Type | What it is |
|---|---|
| `Maybe<T>` | `Some(value)` or `Nothing`. |
| `Checked<T>` | `Ok(value)` or `Bad(fault)`. |
| `Waited<T>` | `Done(value)` or `Late`. |
| `Pool<T, n>` | A fixed store of `n` DMA buffers. |
| `Bounded<T, n>` | An array of at most `n` items, with a count. |
| `Region` | A stretch of memory a function may read or write. |
| `Allocator` | The one source of memory sized at run time. |
| `Stack` | A stack carved from a region. |
| `Core`, `Clock`, `IOPorts` | Parts of the processor. |
| `Pin`, `SPI`, `PWM` | Devices. |
| `DMAChannel`, `DMAToken` | A DMA channel, and a transfer in flight. |
| `Transform<a, b>` | A rotation from the frame `a` to the frame `b`. |
| `vector3` | Three `fixed32`, with a unit and a frame if you name them. |

## Functions with no module

| Function | What it does |
|---|---|
| `wrap(x, T)` `clamp(x, T)` `bits(x, T)` | Convert a number. |
| `length(view)` | The count of a view. |
| `map(list, f)` | An array of the results. |
| `each(list, f)` | Runs `f` for its effect. |
| `reduce(list, first, f)` | Carries a total through the list. |
| `keep(list, f)` | The items where `f` holds, in a `Bounded`. |
| `find(list, f)` | The first item where `f` holds, as a `Maybe`. |
| `any` `all` `count` | Test the items. |
| `sum` `min` `max` | Of a list. `min(a, b)` and `max(a, b)` take two values. |
| `zip` `enumerate` | Pair items with another list, or with their index. They stand after `in` or inside another call. |
| `send(port, value)` | Puts a value on an output port. |
| `validate(value)` | Accepts an untrusted value. |
| `declassify(value)` | Lets a secret out. |
| `fields(shape)` | The fields of a record or layout, during the build. |

Some functions belong to a type: `Clock::hertz`, `Pool::get`, `Pool::give`, `Allocator::get`, `Allocator::give`, `Stack::carve`, `SPI::transfer`, and `view`, `size`, `recover` and `commit` on layouts and journals.
