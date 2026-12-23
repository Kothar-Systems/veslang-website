# A button and a light
> Debounce a button, tell a short press from a long one, and test it with no board.

A short press steps the light through off, slow and fast. Holding for a second switches it off. The library has a `Button` too. This page writes its own, and a module of your project stands in place of the library's.

## The button

```ves project=button file=programs/button/button.ves title=src/button.ves
```

A level counts once four readings in a row agree. The rules on `steady` and `held` say how far each may count, so the last step of both has to be written down. Let the first row run to 200, and `button.held + 1` no longer fits.

## The light

This is the program for the board. Make its project with `ves new light FeatherF405`, and put `button.ves` beside `main.ves` in `src`.

```ves project=button file=programs/button/board.ves title=src/main.ves
```

The build turns on the clock of each port and sets the pins up before `on start`. There's no pull-up setting yet, so the button needs its own resistor: 10 kΩ from the pin to 3.3 V, with the button between the pin and ground. `pc7` is the pin marked 5 on the Feather. Nobody has run this on a physical board yet.

## The test

`button.ves` names no pins, so this program runs it on Linux. It needs a project of its own: type `ves new button_test`, copy `button.ves` into its `src`, and put this in its `src/main.ves`. Each number in `runs` is a count of readings, and the level flips after each one. The short runs are the bounce.

```ves project=button file=programs/button/test.ves title=src/main.ves
```

`ves run button_test` prints the reading at which each press counted:

```out run=button
```
