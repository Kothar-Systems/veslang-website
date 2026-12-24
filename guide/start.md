# The first ten minutes
> From an empty folder to a light and a line of text on a Raspberry Pi Pico 2.

You need a Linux PC, a Pico 2 and a USB cable. Ves doesn't run on Windows or a Mac. There's no release of Ves yet, so today this page shows how it goes. We followed it word for word with a simulated Pico 2. No physical board has seen it yet.

For the first Pico, write `Pico` in place of `Pico2`, and `ves put . listen` in place of `ves run`. Its drive is called RPI-RP2. [Chips and boards](boards.html#the-first-raspberry-pi-pico) says what else differs.

## Make a project

```sh
ves new blinky Pico2
cd blinky
```

The folder holds two files. `build.ves` says which board it is for, and `src/main.ves` is the program. It turns the light over every 500 ms:

```ves title=src/main.ves
reactor Main {
    owns led: Pin = Board::led

    on every 500ms {
        GPIO::toggle(led)
    }
}
```

A `reactor` is a part of the program that waits for something and then acts. This one owns the pin of the light, so no other part can touch it.

## Add a line

Let the board say something as well. Put one line below `GPIO::toggle(led)`:

```ves title=src/main.ves mark=6
reactor Main {
    owns led: Pin = Board::led

    on every 500ms {
        GPIO::toggle(led)
        Log::info("on the board")
    }
}
```

## Run it

```sh
ves run
```

It builds the program and then asks for the board:

```out
Hold BOOTSEL, plug the Pico 2 in, and let go. Waiting for 60 s.
```

BOOTSEL is the button on the board. Do what it says, and this follows:

```out
Copying the program to /media/you/RP2350.
The board took the program and started it.
on the board
on the board
on the board
```

The light blinks, and each line comes from the board over the USB cable. Ctrl+C stops listening. The program goes on.

## Change it

Write `100ms` in place of `500ms`, and type `ves run` again. This time you don't need the button:

```out
The board runs a Ves program and goes into BOOTSEL by itself.
Copying the program to /media/you/RP2350.
The board took the program and started it.
```

It took our simulated board about four seconds. Keep a `Log` line in your program. Without one it has no USB port, and the next `ves run` asks for the button.

## Get it wrong

Leave out the `ms`:

```ves stop=V0110:4
reactor Main {
    owns led: Pin = Board::led

    on every 100 {
        GPIO::toggle(led)
    }
}
```

Or miss a letter:

```ves stop=V0201:5
reactor Main {
    owns led: Pin = Board::led

    on every 100ms {
        GPIO::togle(led)
    }
}
```

Nothing goes onto the board until the program is right. `ves explain V0201` says more about a code, with a program that has the mistake and the same one put right.

## If it doesn't go through

| It says | What to do |
|---|---|
| No board came. | Unplug the board, hold BOOTSEL, plug it in, and only then let go. |
| Nothing has mounted the drive RP2350. Open it in the file manager. | Do that, and it goes on. |
| You may not use /dev/ttyACM0. | Type `sudo usermod -aG dialout $USER` and log in again. |
| More than one board runs a Ves program. | Unplug one of them. |

## With no board

```sh
ves new hello
cd hello
ves run
```

`ves new` with no board makes a program for your computer. This one prints a line and ends:

```out
Hello from Ves.
```

## In the editor

The Ves editor does the same with one key. Make a project on the start screen, type, and press F5. It asks for the button the first time, and what the board prints stands below your code. The editor isn't out yet either.

## Next

[Reading Ves](reading.html) explains the signs. [A first program](first-program.html) goes through a program line by line and then talks to a serial port. [Best features](best.html) has what the build finds for you.
