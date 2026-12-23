# An analog input module
> A documented module that reads the ADC, with limits on time, cycles and stack.

The chip module has `ADC::start` and `ADC::read` for this job. This page writes its own version of the second.

This module reads one channel of the ADC. It shows a public interface with its documentation, its rule and its limits in one file.

```ves file=analog.ves title=src/sensors/analog.ves
```

`Channel` can't be more than 15, so `convert` never asks the chip for a channel it lacks.

`convert` gives `Late` when the conversion takes more than 200 cycles. The caller has to answer that row, so a broken ADC becomes a value the program handles.

The result is `untrusted`, since it comes from outside the program. This program reads it every second. It turns the result into a type with a range, and that into millivolts:

```ves title=src/main.ves
use Sensors::Analog

type Level: u16 ? 0..4095

battery_pin: Pin = pa4 $ {
    analog
}

reactor Gauge {
    owns adc: ADC = adc1
    owns pin: Pin = battery_pin

    on start {
        adc = ADC::start(adc)
    }

    on every 1s {
        when Analog::convert(adc, Analog::battery) {
            Done(raw) -> show(clamp(validate(raw), Level))
            Late -> Log::warn("no reading")
        }
    }
}

divider_ratio: u16 = 2

show(level: Level) = none {
    millivolts: u16 = ((level * 3300) / 4095) * divider_ratio

    Log::info("{millivolts} mV")
}
```

`pa4` is A0 on the Feather, and it is channel 4 of the converter. A battery may give more than the 3.3 V that the pin takes, so two resistors of the same size halve it on the way. `divider_ratio` undoes that, and the log shows the voltage of the battery.

`cycles 400` and `stack 16` are [limits](proofs.html#limits). A change to `convert` that takes longer stops the build.

Nobody has run this on a physical board yet, and we haven't seen a conversion in the emulator.
