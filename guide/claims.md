# Claims
> Every entry of a `$` block, what it claims and where it may stand.

A `$` block follows a body, a type, a value or a placement. It holds one entry on each line. The build checks each entry against the program, and stops at one that fails, has no effect or stands in the wrong place. It takes two on trust, since it can't see what they speak of: `gap`, and the `stack` of a C function.

## On functions

| Entry | What it claims |
|---|---|
| `public` | Other modules may call it. |
| `region iram` | Its code runs from that region. |
| `cycles 40` | It takes at most 40 cycles. |
| `stack 8` | It uses at most 8 bytes of stack, with all it calls and the interrupts that may land on top. |
| `bytes 120` | Its machine code takes at most 120 bytes. |
| `energy 2uJ` | It uses at most 2 microjoules. It needs the energy file of your board. |
| `vectorized` | Its loops use vector instructions. See [for](repetition.html#for) for the targets that have them. |
| `unroll 4` `tile 8` | The shape of its loops. No target acts on them yet, so they stop the build. |
| `decreases fields` | That parameter falls on every recursive call. |
| `depth 8` | At most 8 calls of a recursive function are open at once. One more is a fault. |
| `consteval` | It runs only during the build. |
| `kernel` | It runs on a GPU. No target has one yet, so it stops the build. |
| `naked` | It has no entry or exit code, and may hold assembly. |
| `phase before_dram` | It runs before DRAM is ready, and can't touch it. No target has DRAM yet, so it stops the build. |

## On reactions and raw interrupts

| Entry | What it claims |
|---|---|
| `priority 2` | How urgent it is. 0 is the most urgent. |
| `deadline 500us` | The longest time from the trigger to the end. |
| `gap 1ms` | The least time between two triggers. That's for you to know, and the build relies on it. |
| `overrun drop` | A trigger that comes while it runs is dropped. `latest` keeps the newest, and `fault` faults. |
| `cycles` `stack` `energy` | Limits, as on functions. |

## On types

| Entry | What it claims |
|---|---|
| `public` | Other modules may use it. |
| `align 4096` | Its address is a multiple of 4096. |
| `region sram` | Its values live in that region. |
| `linear` | Its values can't be copied and must be handed on. |
| `release deselect` | That function runs when a path ends still holding one. |
| `sealed` | Only the module that declares it builds a value of it. |
| `kept` | A change to a value of it stays when the reaction faults. |

## On values and placements

| Entry | What it claims |
|---|---|
| `public` | Other modules may use it. |
| `zeroed` | It starts as zero bytes and takes no flash. |
| `region noinit` | It lives in that region. |
| `linear` | It can't be copied. |
| `little` | Its low byte comes first in memory, as on every target. |
| `output` `input` `analog` | The mode of a pin. `output high` sets its level at boot. |
| `open_drain` `two_way` | The mode of a pin on a wire that [another device drives too](pins.html#a-wire-that-two-devices-drive). |
| `fault high` `fault low` | The level of an output pin after its reactor faults. |
| `interrupt tach rising` | Names an interrupt line for the edges of a pin. `falling` and `both` also work. |
| `pins pb6, pb7` | Joins those pins to a device. |

## On a C import

| Entry | What it claims |
|---|---|
| `stack 312` | The stack the C function uses. Every import needs one, and the build relies on it. |
| `name "HAL_Delay"` | The name in C, when Ves can't write it. |
