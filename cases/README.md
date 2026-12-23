# Cases

This folder holds each bug in C, C++, Rust, Ada and Ves. The script builds and runs them, stops if a fix
in Ves fails to build or a bug gets through, and writes what each tool said to `cases/said.json`.

```bash
VES=/path/to/ves sbcl --script site.lisp cases/run
```

`cases/cases.json` says which lines the page shows. The chip case needs `arm-none-eabi-gcc`. Name
cases after the script to run only those.
