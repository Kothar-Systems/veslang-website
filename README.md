# Ves website

The site of the Ves language: https://kothar-systems.github.io/veslang-website/

## Install

It needs [SBCL](https://www.sbcl.org/) and [Quicklisp](https://www.quicklisp.org/beta/). Quicklisp
fetches the libraries that `ves-website.asd` names.

## Example

Change a text in `pages/` or `guide/`, build the site and open it:

```sh
sbcl --script site.lisp
xdg-open index.html
```

`sbcl --script site.lisp tools/check` runs a check instead. Each file in `tools/`, `cases/` and
`bench/` that has a function `main` runs this way. A push to `main` goes live.

## Licences

`web/README.md` names the licence of each font, picture and film. Ves itself is closed source.
