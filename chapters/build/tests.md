# Tests
> `ves test` runs your tests with values of its own, and names what they miss.

A `check` line runs in the build. A test runs on your computer, so it can try millions of values.

## Writing a test

Make a project with `ves new brake`. This module turns the way a pedal moves into brake pressure. The first 20 steps do nothing, and the pressure never goes over 180:

```ves title=src/pressure.ves
module Pressure {
    greatest: u8 = 180

    step(pedal: u8) = u8 {
        when pedal > 20 {
            true -> min(pedal - 20, greatest)
            false -> 0
        }
    } $ {
        public
    }
}
```

A test is a function that gives a `bool`, in a module whose name ends in `Tests`:

```ves title=src/pressure/tests.ves
module Pressure::Tests {
    use Pressure

    rests_without_a_foot() = bool -> Pressure::step(0) == 0

    never_goes_over(pedal: u8) = bool -> Pressure::step(pedal) <= 180

    more_foot_never_brakes_less(one: u8, two: u8) = bool {
        when one <= two {
            true -> Pressure::step(one) <= Pressure::step(two)
            false -> true
        }
    }
}
```

A test with no parameters runs once. A parameter gets a new value in each try, and the tries go on for one second. A `u8` has only 256 values, so here each came up many times:

```text
$ ves test brake
right  rests without a foot
right  never goes over, in 52098944 tries
right  more foot never brakes less, in 23076928 tries

3 tests, none wrong, 2.0 s, seed 793591
```

`ves build` leaves these modules out, so tests take no room on the chip.

## A test that fails

Somebody forgets the limit and writes `true -> pedal - 20`. The test names a pedal that goes over:

```text
WRONG  never goes over
       | for pedal = 202
       it gives false: 182 <= 180
       at src/pressure/tests.ves:6

3 tests, 1 wrong, 3.6 s, seed 808025
```

`ves test brake --seed 808025` tries the same values again.

## Gaps in the tests

`--plant` changes one thing at a time in your code and runs the tests again. It names each change that no test noticed:

```text
$ ves test brake --plant
missed  20 became 21, at src/pressure.ves:5
missed  > became >=, at src/pressure.ves:5
missed  20 became 21, at src/pressure.ves:6
missed  - became +, at src/pressure.ves:6
missed  min(pedal - 20, greatest) became 0, at src/pressure.ves:6
8 changes, 1 noticed by a test, 2 stopped by the build, 5 missed, 2 s
```

Below each it prints the line of code, which we left out here. All three tests are right, and still nothing says how hard the brake should pull. This one does:

```text
starts_softly() = bool {
    Pressure::step(21) == 1 and Pressure::step(100) == 80
}
```

Now one of the eight is missed: `>` became `>=`. For a pedal of 20 both give 0, so no test can notice it.

The command ends with 1 when a change was missed or a test is wrong, so a build server can stop there.

## Limits

- Tests run on your computer, also those of a project for a board. They reach no pin and no register.
- Reactors take no part yet.
- A test that runs longer than 10 s is stopped. `--time 60` gives it more.
- Only a test may use a module of tests. Anything else stops the build with [V0203](errors.html#V0203).
