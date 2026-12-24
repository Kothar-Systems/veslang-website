# Plugins and profiles
> Adding a program of your own to the editor, and seeing where a program spends its time.

## Plugins

A plugin is a folder with a file `plugin.json` and a program in any language. [Write a plugin](editor-write-plugin.html) has a complete one to copy, every field of `plugin.json` and every message.

Put the folder of a plugin here:

```text
~/.config/editor/plugins
```

"Show plugins" in the command list opens the pane that lists them, and "Reload plugins" there finds a folder that you add while the editor is open. The editor asks before a plugin runs for the first time.

A plugin has the rights of your account. It can read, change and delete your files and use the network, so read it before you allow it. The editor asks again when `plugin.json` changes, or a file that its `program` names. It doesn't ask when another file of the plugin changes.

## A profile

A profile is a record of where a program spent its time. "Open profile" in the command list reads three kinds:

- What `perf script` prints.
- One stack on each line, such as `main;work;read 12`.
- What `valgrind --tool=callgrind` writes.

On many computers `perf` needs admin rights, and valgrind doesn't:

```sh
valgrind --tool=callgrind --callgrind-out-file=callgrind.out ./program
```

The pane lists the functions by time beside a flame graph, and each line of the code has its share. A file from callgrind has the cost of each function and each call, without whole stacks. So the flame graph splits the cost of a function among its callers in proportion.
