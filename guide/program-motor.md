# A motor controller
> Commands over a radio link, a speed limit in flash, a tachometer and a deadline.

Two reactors and one raw interrupt drive a motor. `Link` receives packets by DMA and turns them into commands. `Motor` sets the PWM every millisecond. The interrupt counts pulses from the tachometer.

```text
usart1  ->  Link  ->  commands  ->  Motor  ->  pwm1
pa0     ->  interrupt tach  ->  pulses  ->  Motor
flash   <-> Settings
```

## Types

```ves file=motor.ves lines=1-25 title=src/main.ves
```

A `Speed` can't hold more than 4000, so no path through the program can set a higher one. `Settings` is a [journal](journals.html) that keeps the limit through a power loss.

## Wiring

```ves file=motor.ves lines=27-40 title=src/main.ves
```

The pins of the radio, the motor and the tachometer stand in one place. The build sets them up at boot.

## Receiving a packet

```ves file=motor.ves lines=58-94 title=src/main.ves
```

Every path gives the frame back to the pool. When the transfer is late, `Dma::abort` returns the buffer and `drop_frame` gives it back. When the checksum is wrong, `keep_valid` has given it back already.

## The link

```ves file=motor.ves lines=96-120 title=src/main.ves
```

On each start `Link` sends the crash record of the last run, if there is one, so a report comes back from a board in the field. `gap 1ms` states how often the interrupt can come, and `cycles 3000` limits the work it does.

## The motor

```ves file=motor.ves lines=122-156 title=src/main.ves
```

A command may interrupt the timer reaction, because priority 2 is more urgent than 4. `deadline 500us` limits the time from the arrival of a command to the end of the reaction. The rule on `measured` must hold after each one.

## The tachometer

```ves file=motor.ves lines=158-164 title=src/main.ves
```

`pulses` is atomic, so the interrupt and `Motor` may both touch it. `Atomic::swap(pulses, 0)` reads the count and clears it in one step.

## The whole file

```ves file=motor.ves title=src/main.ves
```
