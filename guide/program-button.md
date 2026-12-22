# A button and a light
> Debounce a button, tell a short press from a long one, and test it with no board.

A short press steps the light through off, slow and fast. Holding for a second switches it off.

## The button

```ves project=button file=programs/button/button.ves title=src/button.ves
```

A level counts once four readings in a row agree. The rules on `steady` and `held` say how far each may count, so the last step of both has to be written down. Take out the row for 199 and `button.held + 1` no longer fits.

## The light

```ves project=button file=programs/button/board.ves title=src/main.ves
```

The build turns on the clock of each port and sets the pins up before `on start`. There's no pull-up setting yet, so the button needs its own resistor. Nobody has run this on a physical board yet.

## The test

`button.ves` knows nothing about pins, so this program runs it on Linux. Each number in `runs` is a count of readings, and the level flips after each one. The short runs are the bounce.

```ves project=button file=programs/button/test.ves title=src/main.ves
```

It prints the reading at which each press counted:

```out run=button
```
