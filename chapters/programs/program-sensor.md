# A weather sensor
> A BMP280 on an I2C bus, read once a second, on a Feather or a Pico 2.

The BMP280 measures air pressure and temperature, and the library has a driver for it.

## The wires

Four wires join the sensor to the board:

| On the sensor | On the Feather | On the Pico 2 |
|---|---|---|
| VCC or VIN | 3V | 3V3 |
| GND | GND | GND |
| SCL or SCK | SCL, `pb6` | GP5, `gp5` |
| SDA or SDI | SDA, `pb7` | GP4, `gp4` |

## The program

Make a project with `ves new weather FeatherF405`, and put this in `src/main.ves`:

```ves title=src/main.ves
use Sensor::BMP280

air_bus: I2C = i2c1 $ {
    pins pb6, pb7
}

reactor Weather {
    owns bus: I2C = air_bus
    owns clock: Clock = apb1_clock
    var sensor: Maybe<BMP280::Calibration> = Nothing

    on start {
        bus = I2C::start(bus, clock)
        sensor = BMP280::start(bus, 0x76)
    }

    on every 1s {
        when sensor {
            Some(calibration) -> show(BMP280::read(bus, 0x76, calibration))
            Nothing -> Log::warn("no sensor at 0x76")
        }
    }
}

show(reading: Maybe<BMP280::Reading>) = none {
    when reading {
        Some(air) -> {
            degrees: i32 = air.warmth / 100
            hectopascals: u32 = air.pressure / 100
            Log::info("{degrees} C, {hectopascals} hPa")
        }
        Nothing -> Log::warn("the sensor gave no reading")
    }
}
```

For a Pico 2, make the project with `ves new weather Pico2`. Write `i2c0`, `gp4, gp5` and `core_clock` in place of `i2c1`, `pb6, pb7` and `apb1_clock`. The rest stays.

`air_bus` names the bus and its two pins. The build sets the pins up before `on start` runs.

`BMP280::start` looks for the sensor and reads the numbers it got at the factory. It gives `Nothing` when nobody answers, so the program has to say what happens then. `BMP280::read` gives hundredths of a degree Celsius and pascals.

`degrees` and `hectopascals` have a type written beside them, since Ves doesn't guess the type of a quotient.

## What it prints

The simulated Pico 2 has a BMP280 with fixed values. The program prints this there:

```out
25 C, 1006 hPa
25 C, 1006 hPa
25 C, 1006 hPa
```

With no sensor on the bus it says so once a second and goes on:

```out
no sensor at 0x76
```

Nobody has run it on a physical board yet.

## When it finds no sensor

- Many small boards put the sensor at `0x77`. Try that address in both places.
- SDA and SCL may be the wrong way round.
- The bus needs a resistor of 2 to 10 kilohms from each of the two lines to 3V. Most sensor boards have them.
