# Benchmarks

This folder holds twelve programs in five languages, the shared start-up file and the scripts that
measure them. The scripts run on [SBCL](https://www.sbcl.org/).

```bash
export VES=ves GNAT=gnat COUNTER=count.so CYCLES=cycles STEP=step
sbcl --script site.lisp bench/run WORK out=results.json
```

- `run.lisp` builds each program for each platform, runs it, compares its answer with `expect.lisp`
  and counts its work. It keeps a few gigabytes of images in `WORK`.
- `version6.lisp` counts the instructions of version 6 of Ves, and `time.lisp` and `buildtime.lisp`
  take the times. Run them on a computer that does nothing else.
- `fixed-part.lisp` measures what a program takes when its job does nothing.
- `tools/count.c` is a QEMU plugin that counts instructions, `tools/step.c` counts them on x86, and
  `tools/cycles.c` counts AVR cycles with simavr.
- `GNAT` names the folder of the Alire project's GNAT toolchains for bare boards.
- `results.json`, `version6.json`, `time.json` and `buildtime.json` hold the numbers the pages show.
