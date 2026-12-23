# Ovens and washing machines
> A door that must be shut, a heater that turns itself off, mains power, keys and digits.

An oven must never heat with its door open. In C that rule is a sentence in a manual, and one missing `if` breaks it. The `Appliance` modules turn it into a type.

| Module | What it does |
|---|---|
| `Appliance::Door` | Reads the two switches behind a door, and notices when one sticks. |
| `Appliance::Heater` | Heats only right after a look at a shut door. |
| `Appliance::Mains` | Finds when the voltage of the mains crosses zero, and when to ask a relay so that it switches there. |
| `Appliance::Power` | Gives a part of the full power, by whole waves of the mains or by long periods of a relay. |
| `Appliance::Keypad` | Reads a grid of keys. |
| `Appliance::Digits` | Drives digits with seven segments. |
| `Appliance::Beeper` | Plays short tones. |

## The door and the heater

Two switches sit behind the door, and a relay turns the heater on:

```ves project=oven file=programs/oven/main.ves lines=1-15 title=src/main.ves
```

A hundred times a second the oven looks at the door and says whether to heat:

```ves project=oven file=programs/oven/main.ves lines=17-38 title=src/main.ves
```

`Door::look` gives a `Shut` only while both switches are shut, and nothing else can make one. `Heater::keep_on` uses it up, so each step of heating needs a new look. When the looks stop coming, the output goes off by itself after 100 ms.

Try to heat twice with one look, and the build stops:

```ves stop=V0521:6
use Appliance::Door
use Appliance::Heater

heat_twice(change heater: Heater::Heater, take shut: Door::Shut, now: u32) = none {
    Heater::keep_on(heater, shut, now)
    Heater::keep_on(heater, shut, now + 50)
}
```

`IsBroken` means that the switches didn't agree for a second, as when one sticks. It stays until your program calls `Door::repair`, so keep it in a [journal](journals.html).

`fault low` on the relay turns the heat off when the program itself fails.

These modules don't replace the switches that cut the power by themselves in a machine that is sold. A whole microwave oven runs on the simulated Pico 2, with its keypad, digits, relay and buzzer. Nobody has built it with parts yet.
