# Ves website

The site of the Ves language, served from `main` at
https://kothar-systems.github.io/veslang-website/.

```bash
python3 make.py
```

This writes the pages from `pages/`, `guide/`, `programs/` and `bench/`. It needs the Python package
`markdown`.

- `guide/*.md` holds one chapter each, in the order of `guide/contents.txt`.
- `programs/` holds each version 6 listing that a page shows by name, and `today/` the ones that
  build with today's compiler.
- `guide/errors.txt` holds the error codes, and `targets.py` the targets.
- `benchmarks.py` writes the benchmark tables, the index and a page for each program.
- `highlight.py` colours Ves, C, C++, Rust, Ada, assembly, shell commands and compiler output.
- `tools/check.py` checks every Ves listing, and compares each with the language documents given to
  it.
- `tools/logo.py` draws the marks in `logo/`.
- `fonts/` holds Geist Serif and IBM Plex Mono with their licences.

## Benchmarks

`bench/` holds twelve programs in five languages and the shared start-up file.

```bash
VES=ves COUNTER=count.so CYCLES=cycles STEP=step python3 bench/run.py WORK --out results.json
```

- `run.py` builds each program for each platform, runs it, compares its answer with `expect.py` and
  counts its work. It keeps a few gigabytes of images in `WORK`.
- `tools/count.c` is a QEMU plugin that counts instructions, `tools/step.c` counts them on x86, and
  `tools/cycles.c` counts AVR cycles with simavr.
- `GNAT` names the folder of the Alire project's GNAT toolchains for bare boards.
- `results.json` and `buildtime.json` hold the numbers the pages show.

## Pictures

All come from NASA's Jet Propulsion Laboratory, whose
[policy](https://www.jpl.nasa.gov/jpl-image-use-policy/) lets anyone use them with a credit line and
no claim that NASA endorses anything.

- `img/saturn-*.webp` and `img/card.jpg` are cut from
  [PIA17172](https://photojournal.jpl.nasa.gov/catalog/PIA17172), NASA/JPL-Caltech/SSI. Earth is the
  dot at 5525, 2529 of the original.
- `img/mars-survey-*.webp` are cut from
  [PIA25218](https://photojournal.jpl.nasa.gov/catalog/PIA25218), NASA/JPL-Caltech.
- `img/landing-*` are cut from the film *Perseverance Rover's Descent and Touchdown on Mars*,
  NASA/JPL-Caltech, from 35 to 157 seconds and at five times its speed.
