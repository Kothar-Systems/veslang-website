# Benchmarks

This folder holds twelve programs in five languages and the shared start-up file.

```bash
export VES=ves GNAT=gnat COUNTER=count.so CYCLES=cycles STEP=step
python3 bench/run.py WORK --out results.json
```

- `run.py` builds each program for each platform, runs it, compares its answer with `expect.py` and
  counts its work. It keeps a few gigabytes of images in `WORK`.
- `tools/count.c` is a QEMU plugin that counts instructions, `tools/step.c` counts them on x86, and
  `tools/cycles.c` counts AVR cycles with simavr.
- `GNAT` names the folder of the Alire project's GNAT toolchains for bare boards.
- `results.json` and `buildtime.json` hold the numbers the pages show.
