# Keywords
> Every reserved word, what it does and where the guide covers it.

These words are reserved everywhere. Each is one word with no underscore. The ones people reach for as names are `check`, `collect`, `copy`, `input`, `on`, `output` and `take`.

## Declarations

| Word | What it does | Chapter |
|---|---|---|
| `type` | Declares a type. | [Types](types.html) |
| `choice` | A type that is one of several cases. | [Types](types.html#choices) |
| `record` | A type with named fields. | [Types](types.html#records) |
| `layout` | A type with each field placed by byte or bit. | [Registers](registers.html) |
| `states` | The states a device can be in. | [Registers](registers.html#states) |
| `journal` | A record in flash that survives power loss. | [Journals](journals.html) |
| `reactor` | A unit of work with its own state. | [Reactors](reactors.html) |
| `interrupt` | A raw interrupt, or an interrupt line after `on`. | [Reactors](reactors.html#raw-interrupts) |
| `connect` | Joins an output port to an input port. | [Reactors](reactors.html#ports) |
| `module` | Holds the members of one file. | [Modules](modules.html) |
| `use` | Lets a file drop the front of a module's path. | [Modules](modules.html#using-a-module) |
| `extern` | Imports C functions. | [The CPU](cpu.html#c) |
| `reserve` | Keeps the compiler off a register. | [The CPU](cpu.html#reserved-registers) |
| `check` | A test that runs before every build. | [Build time](build-time.html#checks) |

## Inside a reactor

| Word | What it does | Chapter |
|---|---|---|
| `owns` | Takes a device, pin or region for the reactor. | [Reactors](reactors.html) |
| `var` | A value that changes. | [Values](values.html#state) |
| `ghost` | State that exists only for proofs. | [Contracts](contracts.html#rules-on-state) |
| `input` `output` | Ports. | [Reactors](reactors.html#ports) |
| `on` | Starts a reaction. | [Reactors](reactors.html#reactions) |
| `every` | A timer after `on`, or a test over all values after `check for`. | [Reactors](reactors.html#reactions) |

## Control

| Word | What it does | Chapter |
|---|---|---|
| `when` | The only branch. | [Branching](branching.html) |
| `if` | A guard on a row of a `when`. | [Branching](branching.html#patterns) |
| `for` `in` | Goes through a list. `in` also names a state or a frame. | [Repetition](repetition.html#for) |
| `collect` | Gathers the values of a `for` into an array. | [Repetition](repetition.html#for) |
| `wait` | Polls hardware up to a limit. | [Repetition](repetition.html#waiting-on-hardware) |
| `ret` | Leaves a function early with a value. | [Functions](functions.html) |

## Values and operators

| Word | What it does | Chapter |
|---|---|---|
| `true` `false` | The two values of `bool`. | [Numbers](numbers.html) |
| `and` `or` `not` | Join conditions. | [Operators](operators.html) |
| `as` | Converts a number that must fit. | [Numbers](numbers.html#narrowing-with-a-conversion) |
| `ref` | Gives the address of a value or field. | [Memory](memory.html#raw-memory) |
| `none` | A function that gives nothing. | [Functions](functions.html) |
| `never` | A function that does not return. | [Functions](functions.html) |

## Parameters and types

| Word | What it does | Chapter |
|---|---|---|
| `change` | The function updates the caller's value. | [Functions](functions.html#passing-a-parameter) |
| `take` | The function takes the value over. | [Functions](functions.html#passing-a-parameter) |
| `copy` | The function gets its own copy. | [Functions](functions.html#passing-a-parameter) |
| `untrusted` | Data from outside the program. | [Outside data](outside-data.html#untrusted-values) |
| `secret` | Data that must not steer a branch. | [Outside data](outside-data.html#secrets) |
| `atomic` | A value two pieces of code may share. | [Reactors](reactors.html#raw-interrupts) |
| `dma` | A buffer DMA may write. | [DMA](dma.html) |
| `of` `per` | Give a number a unit. | [Units](units.html) |

## Low level and generated code

| Word | What it does | Chapter |
|---|---|---|
| `asm` | A block of assembly in a naked function. | [The CPU](cpu.html#assembly) |
| `quote` | Holds code as a value. | [Build time](build-time.html#generators) |

## Words with a meaning in one place

These are ordinary names everywhere else.

| Where | Words |
|---|---|
| At the start of a declaration, before a name | `unit` `frame` |
| In the rule of a type | `value` |
| In the promise of a function | `result` |
| After the condition of a `wait` | `within` |
| After the comma of a `for` | `reduce` |
| After `on` | `start` `half` `full` |
| Inside a layout | `at` `byte` `bit` `width` `read` `write` `acknowledge` `consume` `after` `big` `little` `length` `checksum` |
| Inside a journal | `version` `migrate` `from` `old` |
| After `asm` | `touches` |
| After `extern` | `c` |
| After a count | `cycles` |
| Inside a `$` block | Every name on the [claims](claims.html) page |
