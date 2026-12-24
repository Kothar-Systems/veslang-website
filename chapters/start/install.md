# Install Ves
> One file with the compiler, the standard library, the tools and the editor.

Ves is invite only. An invited GitHub account can read all of its source and download the setup. There is no public download, and GitHub shows others a missing page in place of the repositories.

To ask for an invitation, [open an issue on GitHub](https://github.com/Kothar-Systems/veslang-website/issues) with your GitHub name and what you want to build. Everyone can read the issue.

TODAY_VERSION runs on Linux with an x86-64 processor. With an invitation:

1. Sign in to GitHub and accept it. The account needs two factor sign in.
2. Download `ves-setup` from the releases of `veslang-installer`, or fetch it with the GitHub program `gh`. The first line below does that.
3. Start it in the folder with the file:

```sh
gh release download -R Kothar-Systems/veslang-installer -p ves-setup
chmod +x ves-setup
./ves-setup
```

Setup needs no network.

It opens a window, or asks in the terminal where there is no screen.

## What it changes

You choose the parts and the folder. Setup then lists each change to your computer, and makes none before you agree.

- The crypto and math libraries of Ves have not been professionally audited. They may hold mistakes that their tests do not find. Have them reviewed before you rely on them for safety, money or secrets. An audit is planned before version 1.0. Setup asks you to tick that you have read this.
- Ves goes into `~/.local/share/ves`, or into a folder that you name. It needs no root.
- Your shell finds `ves` through one line in its settings or through links in `~/.local/bin`. You can also do that yourself.
- The editor can stand in the menu of your desktop and open `.ves` files.

Only the files of Ves have to be there. You can leave out all the rest.

## Try it

Open a new terminal and type:

```sh
ves new hello
ves run hello
```

```out
Hello from Ves.
```

[The first ten minutes](start.html) goes on from here with a board.

## Programs for another processor

They run in the emulator QEMU on your computer. Setup offers to install it from the packages of your system, and leaves it out unless you tick it. Your system asks for the password, and setup never sees it.

Without QEMU everything builds, and programs for your own computer run. `ves run`, `ves live`, `ves debug` and `ves test` need it for another processor, and they name the program that is missing.

| System | Packages |
|---|---|
| Debian 13 | `qemu-system-x86` `qemu-system-arm` `qemu-system-riscv` `qemu-user` `ovmf` |
| Debian 12, Ubuntu 24.04 | `qemu-system-x86` `qemu-system-arm` `qemu-system-misc` `qemu-user` `ovmf` |
| Fedora | `qemu-system-x86-core` `qemu-system-arm-core` `qemu-system-riscv-core` `qemu-user` `edk2-ovmf` |
| Arch | `qemu-system-x86` `qemu-system-arm` `qemu-system-riscv` `qemu-user` `edk2-ovmf` |

Setup knows the packages of openSUSE, Alpine, Void and Solus as well. On other systems it names what is missing, and you install it.

## The editor

The editor needs glibc 2.34 or later, and X11 or Xwayland. Debian 12, Ubuntu 22.04, Fedora 35 and later ones have that. On Alpine and older systems setup installs all but the editor, and says so.

## Update or remove

A newer setup replaces the parts and keeps your files and settings. This lists what it takes back, and then does it:

```sh
./ves-setup --remove
```

`./ves-setup --help` lists the options for a setup without questions.
