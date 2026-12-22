# Ves website

The site of the Ves language, served from `main` at
https://kothar-systems.github.io/veslang-website/.

```bash
python3 make.py
```

This writes the pages from `pages/`, `guide/` and `programs/`. It needs the Python package
`markdown`.

- `guide/*.md` holds one chapter each, in the order of `guide/contents.txt`.
- `programs/` holds each program and listing that a page shows by name.
- `guide/errors.txt` holds the error codes, and `targets.py` the targets.
- `highlight.py` colours Ves, C, shell commands and compiler output.
- `tools/check.py` checks every Ves listing, and compares each with the language documents given to
  it.
- `tools/logo.py` draws the marks in `logo/`, and `tools/surface.py` the picture in `img/`.
- `bench/` holds the sources of the benchmarks.
- `fonts/` holds Geist Serif and IBM Plex Mono with their licences.
