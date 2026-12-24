# Drones, motors and rockets
> Controllers for drones, motors and rockets, with the sensors and receivers they need.

The library holds whole controllers, and each one says why it stands still.

Nobody has flown or driven anything with them yet. They've run in simulators only. Take the propellers off before you try a drone, and tie it down for its first start.

| Module | What it does |
|---|---|
| `Flight` | Flies a drone with four motors. It holds the angle that the sticks ask for, and comes down by itself when the radio falls silent. |
| `RadioControl` | Reads the sticks and switches of a CRSF, ExpressLRS or SBUS receiver. |
| `Motor` | Holds the torque or the speed of a brushless motor, and measures an unknown one first. It also holds the speed of a geared motor, speaks DShot to a speed controller, and moves stepper motors. |
| `Lidar` | Reads the LD19, LD06, TF-Luna and TFmini, and says whether the way is free. |
| `Sensor` | Reads the MPU-6050, ICM-42688-P and LIS3DH for motion, the BMP280, BMP388 and MS5611 for air pressure, the AS5047P for the angle of a shaft, and the QMC5883 for a compass. It also counts the steps of an encoder. |
| `Rocket` | Knows the parts of a flight, and opens a small parachute at the top and a large one near the ground. It doesn't steer. |

## A spirit level

The light of a Pico 2 is on while the board lies flat. An MPU-6050 on GP4 and GP5 measures the pull of the Earth.

```ves project=level file=programs/level/main.ves title=src/main.ves
```

`Placing::flat` says how the sensor sits in the machine. For another way, name the two printed axes that point to the front and to the ground. The build stops if both are the same.

A broken wire gives `Nothing`, and never a machine that lies still. `sensor.trouble` says why no measurement comes.

## A compass

An MPU-6050 and a GY-271 board on GP4 and GP5 find north, also while they lean. The first sensor tells where down is, and the second one measures the magnetic field.

```ves project=compass file=programs/compass/main.ves title=src/main.ves
```

Lay both sensors flat, with their X arrows pointing the same way. Every machine has iron in it that turns the needle, so the program learns that first. Point each side of the board to the ground in turn, and turn it around slowly there. That takes two or three minutes. Then it prints where the front points:

```out
turn the board around in all directions
0 degrees
90 degrees
225 degrees
```

`find_heading` gives `Disturbed` when the field is stronger, weaker or steeper than that of the Earth. A magnet that changes only the direction goes unnoticed. The degrees count from magnetic north, and `Compass::find_true_heading` turns them into those of a map.

`Correction::pack` makes ten numbers of the lesson, which a [journal](journals.html) can keep. A cart or a boat that nobody can lift learns in one turn on flat ground, with `Compass::GroundLearning`.

## A motor needs a permission

`Motor::Guard` looks at the current, the supply and the encoder before each step. When all is well it gives a permission, and `Bridge::find_shares` uses it up. No program can make one itself:

```ves stop=V0218:6
use Motor::Bridge
use Motor::Field
use Motor::Guard

push_on(levels: [Field::Level; 3], supply: Field::Voltage) = [Bridge::Share; 3] {
    Bridge::find_shares(Guard::Permission { is_given = true }, levels, supply)
}
```

After a fault the motor stays off until somebody has switched it off once. `drive.reason` says what was wrong.

## A wheel that holds its speed

A geared motor with an encoder turns at 1,500 steps a second here, whatever the load. The encoder is on GP10 and GP11, and a motor driver such as the DRV8833 takes the pulses of GP2 and GP3.

```ves project=wheel file=programs/wheel/main.ves title=src/main.ves
```

`wheel_kind` describes the motor: steps a second at full power, seconds until it's near its speed, and how many steps it can tremble while something holds it. Rough numbers are enough.

`Geared::find_fault` names two faults. `Held` means that the wheel stands with much power on it for 0.3 seconds. `Backward` means that the encoder counts against the power, so two wires are crossed. The program takes the power away and says which one it was.

## A stepper motor

A stepper motor loses steps when they come unevenly. `Ramp` works out the pause before each step, so the motor speeds up and slows down gently.

This turns a shaft once every 4 seconds. The driver, such as an A4988, a DRV8825 or a TMC2209, makes 3,200 steps of a turn:

```ves project=turntable file=programs/turntable/main.ves title=src/main.ves
```

`make_stepper(1600, 3200)` allows 1,600 steps a second and adds 3,200 to the speed in each second. A turn takes 2.5 seconds that way.

A stepper motor can't tell when something holds it. `Motor::Home` finds a switch at the end of the way, and `Ramp::go_to` does nothing before that. A second search says how many steps were lost.

## Two motors on a straight line

The axes of a plotter or a mill have to begin and arrive together, or the line gets a bend. `Motor::Line` moves any number of stepper motors that way. This one draws a triangle:

```ves project=plotter file=programs/plotter/main.ves title=src/main.ves
```

The motor with the longest way sets the pace, and each step of the others falls where the line is nearest to it. `go_to` answers `IsMoving` while the motors are on their way, and `IsUnknown` when nobody has said where they stand.

## Why a drone stands still

The propellers turn once the switch was off and then on, with the throttle down, and with a sensor that answers from a machine that lies level. `flight.reason` says what's missing:

| Reason | What it means |
|---|---|
| `SwitchedOff` | The switch is off. |
| `SwitchWasOn` | The switch was on already when the radio came. |
| `ThrottleIsUp` | The throttle is up. |
| `NotLevel` | The drone doesn't lie level. |
| `NoSensors` | The sensor doesn't answer. |
| `NoRadio` | There's no radio. |
| `TippedOver` | The drone has tipped over. |
| `LooseWire` | The turning changed faster than a drone can turn, so a wire is loose. |

## When a parachute opens

`Rocket` asks the barometer, the push sensor and a clock. A charge fires only when two of them agree. In our simulated flight the rocket climbed 488 metres. The small parachute opened 479 metres high, and the large one at 149.

[Motion calls](calls-motion.html) lists every call of these modules.
