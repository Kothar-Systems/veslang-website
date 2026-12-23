#!/usr/bin/env python3
"""Writes the site from the texts, programs and numbers in this folder."""

from builder.chapters import read_contents
from builder.guide import write_guide
from builder.job_pages import write_job_pages
from builder.pages import fill_pages, write_missing_page, write_pages
from builder.results_index import write_results_index
from builder.search import write_search
from builder.styles import write_styles


def main():
    write_styles()
    write_results_index()

    groups = read_contents()
    pages = fill_pages()

    write_search(groups, pages)
    write_guide(groups)
    write_job_pages()
    write_pages(pages)
    write_missing_page()


if __name__ == "__main__":
    main()
