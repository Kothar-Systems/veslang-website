# An analog input module
> A documented module that reads the ADC, with limits on time, cycles and stack.

The chip module has `ADC::start` and `ADC::read` for this job. This page writes its own version of the second.

This module reads one channel of the ADC. It shows a public interface with its documentation, its rule and its limits in one file.

```ves file=analog.ves title=src/sensors/analog.ves
```

`Channel` can't be more than 15, so `convert` never asks the chip for a channel it lacks.

`convert` gives `Late` when the conversion takes more than 200 cycles. The caller has to answer that row, so a broken ADC becomes a value the program handles.

The result is `untrusted`, since it comes from outside the program. A caller can turn it into a type with a range:

```ves
type Level: u16 ? 0..4095

level_of(raw: untrusted u16) = Level -> clamp(validate(raw), Level)
```

`cycles 400` and `stack 16` are [limits](proofs.html#limits). A change to `convert` that takes longer stops the build.

Nobody has run this on a physical board yet, and we haven't seen a conversion in the emulator.
