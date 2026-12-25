# Ves website

The site of the Ves language: https://kothar-systems.github.io/veslang-website/

## Install

It needs [SBCL](https://www.sbcl.org/) and [Quicklisp](https://www.quicklisp.org/beta/). Quicklisp
fetches the libraries that `ves-website.asd` names.

## Example

Change a text in `pages/` or `chapters/`, build the site and open it:

```sh
sbcl --script site.lisp
xdg-open index.html
```

`sbcl --script site.lisp tests/run` tries the pages in Chromium, whose program `CHROMIUM` names. Each
file in `tests/`, `tools/`, `cases/` and `bench/` that has a function `main` runs this way. A push to
`main` goes live.

## Licences

`web/README.md` names the licence of each font, picture and film. Ves itself is a beta that companies sign up for.
