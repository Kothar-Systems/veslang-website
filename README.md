# Ves website

This is the site of the Ves language: https://kothar-systems.github.io/veslang-website/.
Run `python3 make.py` to build it, and open `index.html` to see it. A push to `main` goes live.

- `*.html`, `guide/*.html` and `results/` are built. Change their sources in the folders below.
- `pages/` holds the text of the main pages.
- `guide/` holds the chapters of the guide as `.md`, in the order of `contents.txt`.
- `programs/` holds the Ves programs that pages show.
- `cases/` holds famous bugs in five languages, and `bench/` holds the benchmarks.
- `web/` holds styles, scripts, fonts, pictures and films.
- `data/` holds the lists behind the library and What works pages.
- `tools/` holds the checks and the parts of `make.py`, each with its use in its first lines.
