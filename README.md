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

## Cases

`cases/` holds each bug in C, C++, Rust, Ada and Ves. The script builds and runs them, stops if a fix
in Ves fails to build or a bug gets through, and writes what each tool said to `cases/said.json`.

```bash
VES=/path/to/ves python3 cases/run.py
```

`cases/cases.json` says which lines the page shows. The chip case needs `arm-none-eabi-gcc`. Name
cases after the script to run only those.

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

The pictures of Saturn and Mars come from NASA's Jet Propulsion Laboratory, whose
[policy](https://www.jpl.nasa.gov/jpl-image-use-policy/) lets anyone use them with a credit line and
no claim that NASA endorses anything.

- `img/saturn-*.webp` and `img/card.jpg` are cut from
  [PIA17172](https://photojournal.jpl.nasa.gov/catalog/PIA17172), NASA/JPL-Caltech/SSI. Earth is the
  dot at 5525, 2529 of the original.
- `img/mars-survey-*.webp` are cut from
  [PIA25218](https://photojournal.jpl.nasa.gov/catalog/PIA25218), NASA/JPL-Caltech.
- `img/mars-map-*.webp` is the
  [Viking colour mosaic](https://trek.nasa.gov/mars/) of NASA, JPL and USGS, tinted from its
  brightness.
- `img/stars.bin` holds the 5,023 stars brighter than magnitude 6 in the
  [Yale Bright Star Catalogue](http://tdc-www.harvard.edu/catalogs/bsc5.html).

`film/` is cut from Pexels videos [10675969](https://www.pexels.com/video/10675969/),
[10974794](https://www.pexels.com/video/10974794/), [6755158](https://www.pexels.com/video/6755158/),
[7140928](https://www.pexels.com/video/7140928/) and
[17213788](https://www.pexels.com/video/17213788/), under the
[Pexels licence](https://www.pexels.com/license/).
