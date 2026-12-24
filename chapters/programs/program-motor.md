# A motor loop
> An encoder, a ramp, a PI loop with limits and a stall check, tested against a simulated motor.

The loop runs every millisecond. It reads how far the wheel turned, moves the wanted speed towards the target by at most 2 a step, and works out how hard to push. If it pushes hard for half a second and nothing moves, it stops for good.

## The loop

```ves project=motor file=programs/motor/drive.ves title=src/drive.ves
```

`Speed`, `Duty` and `ErrorSum` carry their limits in the type, so the sum of the errors can't wind up past 64,000.

`bits(count -% state.count, i16)` is how far the wheel turned. The counter wraps at 65,536 and the wheel turns both ways, and this line is right for both.

## The board

Make the project with `ves new motor FeatherF405`, and put `drive.ves` beside `main.ves` in `src`.

```ves project=motor file=programs/motor/board.ves title=src/main.ves
```

`encoder3` is timer 3 of the chip, counting the steps of a wheel from two signals. `wheel` gives it the pins for them, and the build stops with [V0915](errors.html#V0915) when a pin can't carry its signal. `Commander` stands in for whatever sends the speeds.

`compare` counts thousandths of a period. The STM32F405 makes 16,000 periods a second, and there's no way to change that yet. The direction pin switches at once, and a new duty waits for the next PWM period. A bridge that can't take the old duty in the new direction needs the duty at 0 first. Nobody has run this on a physical board yet.

## The test

This runs the same `drive.ves` on Linux against a simulated motor. Type `ves new motor_test`, copy `drive.ves` into its `src`, and put this in its `src/main.ves`. After three seconds the motor jams.

```ves project=motor file=programs/motor/test.ves title=src/main.ves
```

```out run=motor
```

The speed reaches each target, the loop pushes at full duty when the motor jams, and then it gives up. The same loop in C and in Python gives the same duty at all 4,000 steps. Both are [on GitHub](https://github.com/kothar-systems/veslang-website/tree/main/programs/motor).
