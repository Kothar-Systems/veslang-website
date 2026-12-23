# Operators
> Every operator and mark, and the order they apply in.

## What goes wrong in C

C compares before it masks, so this looks at the wrong bit.

```case flags
```

## Arithmetic

| Operator | Result |
|---|---|
| `+` `-` `*` | The exact range, worked out from both sides. |
| `/` `%` | Quotient and remainder. The divisor must not be zero. |
| `+%` `-%` `*%` | Wraps around the type of the left side. |
| `+\|` `-\|` `*\|` | Stops at the ends of the type of the left side. |
| `-x` | Negation. |

## Bits

| Operator | Result |
|---|---|
| `&` `\|` `^` | And, or, exclusive or. |
| `<<` | Shifts left and drops the bits shifted out. |
| `>>` | Shifts right. A signed value keeps its sign. |

## Comparison and logic

| Operator | Result |
|---|---|
| `==` `!=` `<` `<=` `>` `>=` | A `bool`. A comparison never chains. `==` and `!=` also compare lists, records and choices whose cases hold no value. A `Maybe` is taken apart with `when`. |
| `and` `or` `not` | Join conditions. `and` and `or` need parentheses when they meet. |

## Marks

| Mark | Where it stands |
|---|---|
| `?` | Before a rule. |
| `!` | Before a promise about a result. |
| `$` | Before a block of claims. |
| `->` | Before the body of a short function, the result of a row, or the type of a choice. |
| `::` | Between a module or type and its member. |
| `.` | Between a value and its field. |
| `..` | Between the ends of a range, both included. In an array pattern, the rest. |
| `^name` | In a pattern, the value that `name` already holds. |
| `_` | In a pattern, anything. |
| `~` | In a generator, puts a value into quoted code. |

Ves has no `++`, `--` or `+=`.

## Order

From the tightest to the loosest:

1. A call `f(x)`, a path `A::b`, a field `a.b`, an index `a[i]`
2. Negation `-x`
3. `x as T`
4. `*` `/` `%` `*%` `*|`
5. `+` `-` `+%` `-%` `+|` `-|`
6. The range `a..b`
7. Comparisons
8. `not`
9. `and`
10. `or`

The bit operators stand outside this order. Beside a comparison, an arithmetic operator or a different bit operator they need parentheses:

```ves stop=V0505:2
flags: u8 = 0x81
top_set: bool = flags & 0x80 != 0
```
