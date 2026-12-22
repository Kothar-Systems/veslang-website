# Units, frames and age
> Quantities that can't be mixed up, directions that belong to a frame, and readings that expire.

## What goes wrong in C

To C a number is just a number, so pound seconds go into newton seconds with no warning.

```case orbiter
```

## Units

```ves
unit rpm
unit m
unit s

target_speed: fixed32 of rpm = 1200
```

`fixed32 of rpm` is a number that carries its unit. Adding two units stops the build:

```ves stop=V0610:6
unit rpm
unit volt

target_speed: fixed32 of rpm = 1200
supply: fixed32 of volt = 12
mixed: fixed32 of rpm = target_speed + supply
```

`m per s` divides one unit by another. Units exist only during the build and take no bytes.

The build doesn't catch every mix yet. A list literal or a `map` puts plain numbers into a vector that has a unit, and nothing stops it.

## Frames

A direction means something only in a frame of reference. The body of a drone and the ground under it are two frames.

```ves
unit m
unit s

frame body
frame world

to_world(
    attitude: Transform<body, world>,
    velocity: vector3 of m per s in body,
) = vector3 of m per s in world {
    transform(attitude, velocity)
}
```

A velocity in `body` can't be added to one in `world`. `transform` is the way from one to the other, and it needs the attitude that relates them.

```ves stop=V0611:6
frame body
frame world

pitch: fixed32 in body = 10
heading: fixed32 in world = 5
combined: fixed32 in body = pitch + heading
```

## Age

`fresh<T, 5ms>` is a value read within the last 5 ms.

```ves
type Speed: u16 ? 0..4000

throttle(speed: fresh<Speed, 5ms>) = u16 -> speed / 4

reactor Governor {
    var level: u16 = 0
    input speeds: Speed

    on input speeds(speed) {
        level = throttle(speed)
    }
}
```

`speed` arrived with this reaction, so it is fresh. Passing a reading kept from an earlier reaction stops the build with [V0620](errors.html#V0620) when it may be older than 5 ms.

## Fractions

`fraction16` and `fraction32` hold values from -1 up to 1, for filters on chips with no FPU. A sum of fractions gives a `fixed32`, and `clamp` brings it back.

```ves
levels: [fraction16; 4] = [0.5, 0.25, -0.25, 0.75]
average_level: fraction16 = clamp(sum(levels) / 4, fraction16)
```

## Floats

A float type can carry a range too. NaN and infinity lie outside every range, so an `Angle` is always a number.

```ves
type Angle: f32 ? -180.0..180.0

turn(heading: Angle, by: Angle) = Angle -> clamp(heading + by, Angle)
```
