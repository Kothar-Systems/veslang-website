# Firmware in C
> `ves translate` writes C in Ves, runs both versions and compares their answers.

## Two functions

This C adds up readings and finds their mean:

```c title=readings/readings.c
#include <stdint.h>

uint32_t add_all(const uint16_t *data, int count)
{
    uint32_t total = 0;

    for (int i = 0; i < count; i++) {
        total += data[i];
    }

    return total;
}

uint16_t find_mean(const uint16_t *data, int count)
{
    return add_all(data, count) / count;
}
```

`ves translate` leaves the C files as they are, and writes a project beside them:

```out
$ ves translate /home/me/readings
2 of 2 functions translated, in 1 module under /home/me/readings_ves/

2 lists that may hold 4096 items, since no call says how many there are:
  readings.c:3: data
  readings.c:14: data

C and Ves give the same answers in 2 of 2 functions, each run on up to 200 inputs.
```

The comparison needs a C compiler named `cc`. `--no-compare` leaves it out.

## Proofs for the translated code

The new project builds with `proof = Flow`, which leaves checks in the running program. Set it to `Errors`, and the build asks for proofs:

```ves stop=V0504:5
add_all(data: [u16; ..4096], count: i32) = u32 {
    var total: u32 = 0

    for i in 0..(count - 1) {
        total = total +% data[i]
    }

    total
}
```

`count` can be larger than the list. The C then reads past its end, and GCC and Clang say nothing, even with `-Wall -Wextra`. `find_mean` stops the build as well, since `count` may be 0:

```out
error[V0502]: wrap(count, u32) may be zero, and nothing divides by zero
```

In Ves a list knows its length, so `count` isn't needed at all. The rule after `?` asks every caller for at least one reading:

```ves
find_mean(data: [u16; ..4096]) = u16 ? length(data) > 0 {
    total = for one in data, reduce sum: u32 = 0 {
        sum +| one
    }

    clamp(total / length(data), u16)
}
```

## Registers and the main loop

Firmware works too. Registers at fixed addresses become a [layout](registers.html), so a function that touches one says so in its first line. The endless loop of `main` becomes a reaction, and the core sleeps through each `HAL_Delay`:

```c title=firmware/light.c
#define GPIOA_BASE 0x40020000UL
#define GPIOA_MODER (*(volatile uint32_t *)(GPIOA_BASE + 0x00))
#define GPIOA_BSRR (*(volatile uint32_t *)(GPIOA_BASE + 0x18))

int main(void)
{
    GPIOA_MODER |= 1u << 10;

    while (1) {
        GPIOA_BSRR = 1u << 5;
        HAL_Delay(50);
        GPIOA_BSRR = 1u << 21;
        HAL_Delay(150);
    }
}
```

This is the module with the registers:

```ves shown title=firmware_ves/src/devices.ves
module Devices {
    type GpioaRegisters: layout {
        moder: u32 at byte 0 read write
        bsrr: u32 at byte 24 read write
    } $ {
        public
    }

    gpioa: GpioaRegisters at 0x4002_0000 $ {
        public
    }
}
```

`USART1_IRQHandler` becomes `on interrupt usart1`, and `SysTick_Handler` becomes `on every`.

## Gaps

What has no counterpart in Ves becomes a gap, and the build stops there with [V0225](errors.html#V0225) until you write that part:

```out
gap("board.c:38: this line calls HAL_UART_Transmit, which is not in this folder")
```

Memory from the heap, unions, functions kept as values, casts that show data as another type and most assembly end that way, and so do calls of functions that are not in the folder. The command lists every gap. To keep a C library as it is, [link it](cpu.html#c).
