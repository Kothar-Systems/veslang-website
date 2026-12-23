#!/usr/bin/env python3
"""Writes the site from the texts, programs and numbers in this folder."""

from builder.guide import read_contents, write_guide
from builder.job_pages import write_benchmarks
from builder.pages import write_missing, write_pages
from builder.search import write_search
from builder.styles import write_styles


def main():
    write_styles()
    groups = read_contents()
    write_search(groups)
    write_guide(groups)
    write_benchmarks()
    write_pages()
    write_missing()


if __name__ == "__main__":
    main()
