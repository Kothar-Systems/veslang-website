# Registers
> Layouts, field access, device states, and what the build refuses.

## Layouts

A layout places every field by byte or bit. It describes a register block, a packet, a DMA descriptor or a page table entry.

```ves
type USARTStatus: layout {
    ready: bool at bit 7 read
    overrun: bool at bit 3 read
    received: bool at bit 5 read
}

type USARTControl: layout {
    receive: bool at bit 2
    transmit: bool at bit 3
    receive_interrupt: bool at bit 5
    enable: bool at bit 13
}

type USART: layout {
    status: USARTStatus at byte 0
    data: untrusted u8 at byte 4 read after status.received
    outgoing: untrusted u8 at byte 4 write
    baud: u16 at byte 8 write
    control: USARTControl at byte 12
} states {
    Off ? control.enable == false
    On ? control.enable == true
}
```

The chip module of the Feather has a `USART` already, and a second type of that name stops the build with [V0202](errors.html#V0202). To try this listing, write `target = CortexM4` in place of `board = FeatherF405` in `build.ves`. The last listing under Access and those under States use the `USART` of the chip module, so they need the board.

Fields may not overlap. A field to read and a field to write may share a position, as `data` and `outgoing` do for a register that gives the byte received and takes the byte to send.

## Access

A field is read and written unless it says otherwise.

| Word | Meaning |
|---|---|
| `read` | Read only. |
| `write` | Write only. |
| `acknowledge` | Writing 1 clears it, as status flags often work. |
| `acknowledge 0` | Writing 0 clears it, as in the timers of the STM32. |
| `consume` | Reading clears it. |
| `after flag` | May be read only after a wait on that flag. |

Every access happens once, in the order written, and reaches a whole word of 32 bits. Reserved bits keep their value.

`uart.control.enable = true` is a read, a change of one bit and a write. That is wrong for a flag that clears when written, so the build refuses it:

```ves stop=V0902:6
type UARTForget: layout {
    overrun: bool at bit 10 acknowledge
}

forget_overrun(change forget: UARTForget) = none {
    forget.overrun = not forget.overrun
}
```

This is how the Pico 2 forgets a lost byte. `forget.overrun = true` does it, and the build writes nothing else to that register.

A flag that the write leaves as it is stops the build too. The help shows both ways out, since only the data sheet knows which number clears it:

```ves stop=V0917:6
type AlarmStatus: layout {
    update: bool at bit 0 acknowledge 0
}

clear_update(change status: AlarmStatus) = none {
    status.update = true
}
```

When several flags share a register, clearing one leaves the others as they are.

Writing a device needs the right to change it. A plain parameter only reads:

```ves stop=V0909:2
turn_on(usart: USART) = none {
    usart.control.enable = true
}
```

A flag without `after` is read like any field, so a reaction can look at it and go on:

```ves
log_errors(port: USART) = none {
    when port.status.overrun {
        true -> Log::warn("a byte was lost")
        false -> none
    }
}
```

## States

A layout may name the states a device can be in, each with a rule over its fields. `USART in On` is then a type.

```ves
baud_divisor(clock: Clock, baud: u32) = u16 ? baud > 0 -> clamp(Clock::hertz(clock) / baud, u16)

start_usart(take usart: USART in Off, clock: Clock) = USART in On {
    usart.baud = baud_divisor(clock, 115_200)
    usart.control.receive = true
    usart.control.enable = true

    usart
}
```

The build follows the writes and checks that `start_usart` leaves the device in `On`. Starting it twice stops the build, because the second call needs a device in `Off`:

```ves stop=V0905:19
port: USART = usart2 $ {
    pins pa2, pa3
}

start_usart(take usart: USART in Off, clock: Clock) = USART in On {
    usart.baud = clamp(Clock::hertz(clock) / 115_200, u16)
    usart.control.receive = true
    usart.control.enable = true

    usart
}

reactor Serial {
    owns usart: USART = port
    owns clock: Clock = apb1_clock

    on start {
        usart = start_usart(usart, clock)
        usart = start_usart(usart, clock)
    }
}
```

A function that takes `USART in On` can't be called with a device nobody turned on.
