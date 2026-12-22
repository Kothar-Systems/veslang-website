# An analog input module
> A documented module that reads the ADC, with a time limit and measured costs.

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

`cycles 260` and `stack 16` are limits. Once version 6 [measures them](proofs.html#limits), a change to `convert` that takes longer will stop the build.
