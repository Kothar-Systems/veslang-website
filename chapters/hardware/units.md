# Units, frames and age
> Quantities with a unit, directions that belong to a frame, and readings that expire.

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

`m per s` divides one unit by another. A product works out its unit too, so `m per s` times `s` is `m`. Units exist only during the build and take no bytes.

The items of a list need the right unit too. Here two plain numbers go into a velocity:

```ves stop=V0610:5
unit m
unit s

drift(east: fixed32, north: fixed32) = vector3 of m per s {
    [east, north, 0.0]
}
```

## Frames

A direction means something only in a frame of reference. The sensor on a drone sits at an angle in the body, and the body tilts over the ground. That makes three frames.

```ves
unit m
unit s

frame sensor
frame body
frame world

mount: Transform<sensor, body> = Transform::from_rows(
    [[0.0, 1.0, 0.0], [-1.0, 0.0, 0.0], [0.0, 0.0, 1.0]],
)

seen_from_world(
    reading: vector3 of m per s in sensor,
    attitude: Transform<body, world>,
) = vector3 of m per s in world {
    Transform::turn(Transform::join(mount, attitude), reading)
}
```

`mount` says how the sensor sits in the body, and `attitude` says how the body lies in the world. `Transform::join` makes one turn out of the two. `Transform::turn` takes the reading through it.

Join them in the wrong order and the build stops:

```ves stop=V0611:9
frame sensor
frame body
frame world

sensor_to_world(
    mount: Transform<sensor, body>,
    attitude: Transform<body, world>,
) = Transform<sensor, world> {
    Transform::join(attitude, mount)
}
```

`from_rows` takes only a rotation. Leave out the minus sign and the rows describe a mirror image, so the build stops with [V0410](errors.html#V0410).

Each join rounds a little, so a long chain of joins drifts away from a rotation. `Transform::straightened` turns it back into one. Call it at least every 50 joins. It can't bring back the direction that the rounding lost.

Two angles in different frames don't add up either:

```ves stop=V0611:6
frame body
frame world

pitch: fixed32 in body = 10
heading: fixed32 in world = 5
combined: fixed32 in body = pitch + heading
```

One item taken out of a vector keeps its unit and has no frame, so the build can't check the frame of a single item.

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

`speed` arrived with this reaction, so it counts as fresh. The age starts when the reaction is triggered, so the sender has to send a reading as soon as it has it. Passing a reading kept from an earlier reaction stops the build with [V0620](errors.html#V0620) when it may be older than 5 ms.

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
