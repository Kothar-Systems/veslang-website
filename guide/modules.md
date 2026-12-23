# Modules
> One module for each file, `public`, `use`, and documentation the tools can read.

## One file, one module

Every file under `src` except the entry file holds one module named for its path.

```ves title=src/format/hex.ves
module Format::Hex {
    digit(nibble: u8) = u8 ? nibble <= 15 {
        when nibble {
            0..9 -> 0x30 + nibble
            10..15 -> 0x57 + nibble
        }
    } $ {
        public
    }
}
```

Only members with `public` in their `$` block can be reached from outside. A function on one line takes the block behind it, as in `double(value: u8) = u16 -> value * 2 $ {`. A public function writes every rule its callers must meet, so its signature is the whole contract.

## Using a module

`::` reaches a member. `use` names a module, and from there on its last name is enough. `Format::Hex` becomes `Hex`.

```ves title=src/debug/port.ves
module Debug::Port {
    use Format::Hex

    send_byte(change ports: IOPorts, byte: u8) = none -> X86::outb(ports, 0x3F8, byte)

    send_hex(change ports: IOPorts, value: u64) = none {
        each(0..15, (index) -> send_byte(ports, Hex::digit(nibble_at(value, 15 - index))))
    } $ {
        public
    }

    nibble_at(value: u64, index: u8) = u8 ? index <= 15 -> wrap(value >> (index * 4), u8) & 0x0F
}
```

`use` names a module and never a single item. A reader of `Hex::digit` can always see where it came from.

The library is modules too, such as `DMA`, `Memory`, `Log` and `GPIO`. The names in `build.ves`, the chip module and `Board` are visible in every file.

## Documentation

Ves has no comments inside a body. A magic number gets a name, and a reason goes above the function. Four tags hold documentation, each above the thing it describes.

```ves title=src/sensors/analog.ves
@module """
Reads analog inputs through ADC1, one channel at a time.
"""
module Sensors::Analog {
    @type """
    An ADC1 input pin. The F405 has 16 external channels.
    """
    type Channel: u8 ? 0..15 $ {
        public
    }

    @doc """
    The channel wired to the battery divider.
    """
    battery: Channel = 4 $ {
        public
    }
}
```

`@module` stands above a module, `@type` above a type, `@function` above a function and `@doc` above anything else. A tag above the wrong kind of thing stops the build.

An editor shows the text on hover, beside the signature and its rule.
