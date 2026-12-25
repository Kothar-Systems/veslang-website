# The Ves editor
> Making a project, finding your way, running it here or on a board, tests, breakpoints and Git.

The editor builds, runs and debugs a Ves program while you write it. It runs on Linux and uses the `ves` that you installed. The start page names its version, or says what is missing. It links to the guides, and "Use your own picture" changes its photo. Every command is in the menu bar with its keys, and `Ctrl+Shift+P` searches them. In a terminal, `ves-editor --help` lists the options.

## A first program in the editor

1. Choose "New project" on the start page. Enter a name, check the location, choose the board and press `Enter`.
2. Type. Errors stand beside their line. `F8` goes to the next one, also in the other open files, and `Ctrl+.` takes the fix that is offered.
3. Press `F5`. What the program prints appears below. A program that waits for input takes it from the line under its output. `Shift+F5` stops it.

`Ctrl+C` or a right click copies a line of the output or of the list of problems. The menu of the right click copies all of them.

On a Raspberry Pi Pico 2 the first `F5` asks you to hold BOOTSEL while you plug the board in. After that, a program that prints can be replaced without the button.

## Choosing where it runs

The name beside Run is the place where the next program runs. A click on it opens the list:

| Group | What it has |
|---|---|
| Local | This computer. |
| Emulated | PCs, boards and other processors that [QEMU](#programs-without-a-board) runs here. |
| Network connected | The computers you added, and "Add a device". |
| Serial | Boards on USB, each with "Plugged in" or "Not plugged in". |

The editor finds a Raspberry Pi Pico or Pico 2 on USB by itself. A project for a board takes it at once, unless you picked another place.

## Running on another computer

A program for Linux can run on any Linux computer that you reach over SSH:

1. Choose "Add a device" in the list beside Run, and enter its address, such as `user@192.168.1.20`, or a name from your SSH settings.
2. Press `F5`. The editor builds for the processor of that computer, copies the program there and shows what it prints.

SSH has to work with a key, without asking for a password. The program gets no arguments. It lies in your home folder there as `ves_program`, and the next run replaces it. The computer needs an x86-64, Arm or 64 bit RISC-V processor.

## Keys

| To do | Keys |
|---|---|
| Search files, symbols, commands and text in one box | `Ctrl+P`, and `Tab` for the next kind |
| Take the chosen row of the completions | `Tab` |
| Open the completions | `Ctrl+Space` |
| Show the parameters of a call again | `Ctrl+Shift+Space` |
| Go to a symbol in the project or in the file | `Ctrl+T`, `Ctrl+Shift+O` |
| Go to the definition, find all references, go back | `F12`, `Shift+F12`, `Alt+Left` |
| Rename a symbol in every file | `F2`, and `Ctrl+Z` takes it back in every file |
| Search in files | `Ctrl+Shift+F` |
| Format the file | `Ctrl+Shift+I` |
| Close what is in front, such as the settings, and then the file | `Ctrl+W` |
| Fold a block, unfold it | `Ctrl+Shift+[`, `Ctrl+Shift+]` |
| Change the size of the text | `Ctrl+=`, `Ctrl+-` |
| Zoom the whole window | `Ctrl+Alt+=`, `Ctrl+Alt+-` |
| Open the settings, with the keys of every command | `Ctrl+,` |
| Open help | `F1` |

`Ctrl+T` finds the calls of Ves by what they do as well. `print` leads to `Log::info`.

`Enter` ends the line while the completions are open. It takes a row only after you moved in the list or opened it with `Ctrl+Space`. The list shows the signature and the text of the chosen row.

`(` and `,` show the parameters of the call and mark the one you are at. `Escape` closes the box.

"Replace all" in all files changes them without saving, and one `Ctrl+Z` takes all of it back.

`Ctrl+=` and `Ctrl+-` count until the window closes. The settings keep a size for good. "Version and licences" in the menu Help lists the version of every part you have.

## What the program takes of the chip

A project for a board opens the panel "Chip". It has the room taken in each memory, the stack at its worst, and the bytes, stack and cycles of every function. It asks the compiler again after each save, and what grew has a plus beside it. A click on a row goes to the function.

A reaction with a `deadline` has a bar there, with the longest time to its end against the time it has. A click on the bar lists all that can delay it, in cycles.

The same figures stand beside the first line of each function. "Cost beside the code" in the settings turns that off.

"Pins" draws the board and writes beside each contact what takes it. A click on a contact goes to its line. The Raspberry Pi Pico and Pico 2 have a drawing, and other boards have a list.

`Ctrl+Alt+M` shows how the type at the caret lies in memory. You see its bytes in rows of 8, or the bits of a register from 31 down to 0 with the mask of each field. It also shows the padding, and an order of the fields that takes less room.

## Changing a program while it runs

Save the file. A program on this computer or in an emulator takes in the code at once and keeps its values. The last row of the window says which value starts anew and why. "Update while it runs" in the settings turns this off.

While a program runs, the bar under the menu has its processor time and memory. A click on them opens "Performance", with a lane for each reaction that has its longest run and marks where it began late.

## Programs without a board

The emulator QEMU runs firmware on your computer. The editor starts it on `F5`, shows what the program prints, and sets breakpoints in it as anywhere else. Install it first, on Debian 13 with:

```sh
sudo apt install qemu-system-x86 qemu-system-riscv qemu-system-arm ovmf
```

`ovmf` is the UEFI of a PC. On Ubuntu 24.04 the package for RISC-V is `qemu-system-misc`. On Fedora it's:

```sh
sudo dnf install qemu-system-x86 qemu-system-riscv qemu-system-arm edk2-ovmf
```

Then choose one of these boards for a new project, or in the list beside Run for one you have:

| Board | Program of QEMU |
|---|---|
| PC with x86-64 | `qemu-system-x86_64` |
| RISC-V, 32 bits | `qemu-system-riscv32` |
| RISC-V, 64 bits | `qemu-system-riscv64` |
| BBC micro:bit | `qemu-system-arm` |
| Feather STM32F405 | `qemu-system-arm` |

Without QEMU the editor still builds the program, and the output names what is missing.

"Program arguments" under Debug asks for the words that the program starts with, and keeps them. [A system for a PC](kernel.html) takes a disk and UEFI that way:

```text
--disk disk.img --uefi
```

A path starts at the folder of the project, so the name of a file in it is enough, and `../disk` is a folder beside it. Put a name with spaces in double quotes.

You can start QEMU with a command of your own, such as one with more devices. Name the command in the settings file. `F5` then runs it and shows what it prints, without breakpoints:

```json
{
  "live": { "command": [] },
  "languages": [{ "name": "ves", "run": ["make", "-C", "{project_folder}", "run"] }]
}
```

## Translating C

An open C file gets the offer "Translate to Ves". It translates every file of the folder, runs both versions and says whether their answers are the same. "Open the result" shows the Ves, which lies beside the C in a folder with `_ves` at the end of its name. [Firmware in C](translate.html) has an example and the [gaps](translate.html#gaps).

## Running the tests

"Test" in the bar, or `Ctrl+Shift+T`, runs the [tests](tests.html) of the project. The panel "Tests" names each one that is wrong, with the smallest values that break it. A click on its place goes there. A program that runs goes on meanwhile.

## Breakpoints and steps

`F9` or a click left of a line number sets a breakpoint, and `F5` runs to it. Beside an empty line it goes to the next line with text. `F10` steps over a call, `F11` into it and `Shift+F11` out of it. `F5` goes on.

While the program stands, its values are beside their lines and in the panel "Values", with the calls that led there. The pointer on a name shows its value too. You can read the values and not change them yet.

"Breakpoints" lists them all. Choose one to give it a condition, such as `frame > 100`, or a number of times to pass by. A click on its dot turns it off and on.

## The terminal

"Show terminal" opens one in the folder of the project, and "New terminal" puts another beside it. The command `ves` works in both. Closing the panel leaves the shells running, and "Close terminal" ends one.

## Arranging the window

Drag the tab of a panel to a side of the window, or onto other tabs. Drag a file's tab to the right or down to see two files at once. Drag a tab out of the window, and it gets a window of its own. The editor keeps the arrangement. "Reset layout" under View, Window layout, brings the first one back.

A right click in the list of files makes, renames and removes files. What you remove goes to the trash. When you rename a Ves file, its module gets the new name in every file that uses it. Those files are changed and not saved yet.

## Changes and commits

| To do | Keys |
|---|---|
| List the changed files and commit | `Ctrl+Shift+G`, then Space selects a file and `Enter` in the message field commits |
| Compare the file with the last commit | `Alt+D`, where Space stages a single change |
| List the commits of the file | `Alt+H` |
| See who changed the line | `Alt+B` |
| Go to the next merge conflict | `Alt+M` |

The editor notices when an open project becomes a Git repository.

## Files the editor keeps safe

- Unsaved changes come back after a crash. The next start opens the project they belong to, and a text of no project gets a tab that names its folder. What you typed in the last 1.5 seconds before the crash can be lost.
- When a file was saved after its unsaved copy, the editor opens the file. The older text stands in a tab without a name.
- After a crash the 20 newest unsaved texts come back. "Bring back more unsaved text" in the command list brings the next 20.
- A file outside the project that `F12` or `Ctrl+T` opens is read only. "Open file" opens it for editing.
- Opening another project closes the files of the first one, after asking about unsaved text.
- A file of over 256 MB doesn't open, and the message has its size.

[Plugins and profiles](editor-plugins.html) has what you can add, and how to see where a program spends its time. [Write a plugin](editor-write-plugin.html) has a complete plugin.
