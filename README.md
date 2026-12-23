# Ves website

The site of the Ves language: https://kothar-systems.github.io/veslang-website/

## Install

It needs Python 3.11 or later and one package:

```sh
pip install markdown==3.7
```

## Example

Change a text in `pages/` or `guide/`, build the site and look at it:

```sh
python3 make.py
python3 -m http.server
```

A push to `main` goes live.

## Licences

`web/README.md` names the licence of each font, picture and film. Ves itself is closed source.
