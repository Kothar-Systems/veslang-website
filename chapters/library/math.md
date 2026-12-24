# Math
> Functions that give the closest answer, angles, numbers as text and random numbers.

The math library is written in Ves and uses whole numbers inside, so it needs no float unit. A program gets the same bits on every processor.

| Module | What it holds |
|---|---|
| `Math::Float32` | 24 functions of one `f32`, powers, `length` of a pair and `angle_of`. |
| `Math::Float64` | Sine, cosine and tangent, powers, logarithms, square roots and cube roots. |
| `Math::Fixed32` `Math::Fraction16` `Math::Fraction32` | Fixed point, for chips and filters with no floats. |
| `Math::Turn` | Angles as parts of a turn, which wrap by themselves. |
| `Math::Whole` | Roots, powers and divisors of whole numbers. |
| `Text::NumberText` | Numbers to text and back, with no heap. |
| `Random::` | Generators, ranges, normal draws and shuffles. |

## Floats

24 functions of `Math::Float32` take one number and give the `f32` closest to the true answer. We tried them on every input they take. `power`, `length` and `angle_of` take two numbers, which is too many pairs to try, and we tested those on random and hard ones. An `f64` has too many values as well, so the same goes for `Math::Float64`. [The results](../math.html) are beside those of C. The library has not been professionally audited.

```ves
use Math::Float32

check Float32::square_root(16.0) == 4.0

height(angle: f32) = f32 -> Float32::sine(angle)
```

`power(base, exponent)` takes any exponent for a base above 0, and `power_whole` takes a whole exponent for a base below 0 too:

```ves
use Math::Float32
use Math::Float64

check Float32::power(2.0, 0.5) == 1.4142135
check Float32::power_whole(-2.0, 3) == -8.0
check Float64::logarithm_ten(1000.0) == 3.0
```

Angles are in radians here.

A function says which inputs it takes, as `exponential(x)` does with `x <= 88.72283`, and the build proves it at each call.

## Angles

`angle_of` gives the angle of a vector in all four quarters, like `atan2f` in C. A boat that stands still has no course, so the build makes you write that row:

```ves
use Math::Float32

find_course(north: f32, east: f32, last_course: f32) = f32 {
    when Float32::angle_of(east, north) {
        Some(angle) -> angle
        Nothing -> last_course
    }
}
```

A `Turn32` counts in parts of a turn. 350 degrees and 20 more is 10 degrees with no test, because the number wraps where the circle does:

```ves
use Math::Turn

turned(heading: Turn::Turn32, by: fixed32) = Turn::Turn32 {
    heading +% Turn::from_degrees_32(by)
}
```

## Numbers and text

```ves
use Text::NumberText

gain_of(line: [u8; ..32]) = fixed32 {
    when NumberText::to_fixed32(line) {
        Some(gain) -> gain
        Nothing -> 1.0
    }
}
```

| Function | What it does |
|---|---|
| `from_f32` `from_f64` `from_fixed32` `from_fraction16` `from_fraction32` | The shortest decimal that reads back as the same number. |
| `from_u64` `from_i64` | A whole number in base 10. |
| `hexadecimal(value, least)` `binary(value, least)` | Base 16 or 2, with zeros in front up to `least` digits. |
| `to_f32` `to_f64` `to_fixed32` `to_fraction16` `to_fraction32` | The number nearest to a decimal such as `-12`, `.5` or `2.5e-7`. |
| `to_u64` `to_i64` `to_hexadecimal` `to_binary` | A whole number from its digits. |

A text that is no number gives `Nothing`, and so does a number outside the type. [The tests and the speed](../math.html#text) are beside those of C, C++ and Rust.

## Random numbers

`Philox` works out any number of a run from its seed and its place. So a test that failed at draw 90,000 can start there:

```ves
use Random::Philox
use Random::Range

roll(seed: u64, number: u64) = u32 {
    1 + Range::below(6, (at) -> Philox::word_at(seed, 0, number +% (at as u64)))
}
```

A reactor that needs one number after the other keeps a generator as state:

```ves
use Random::Carry
use Random::Range

reactor Dice {
    var numbers: Carry::Generator = Carry::start(7, 0)

    on every 1s {
        throw: u32 = 1 + Range::below(6, (_) -> Carry::next(numbers))
        Log::info("{throw}")
    }
}
```

| Module | For |
|---|---|
| `Random::Philox` | Simulations and tests, where a draw must be found again. |
| `Random::Carry` | Small chips. It holds 8 bytes. |
| `Random::Xoshiro` | Speed on 64 bit processors. |
| `Random::Range` | Numbers in a range, picks and shuffles, with no division. |
| `Random::Real` `Random::Normal` `Random::Exponential` | Draws from 0 to 1, around a mean, and between events. |
| `Random::Keys` | Keys. Never use the others for those. It starts from the noise of the kernel on Linux, and on a chip from a source that `Crypto::Random` has tested. |
