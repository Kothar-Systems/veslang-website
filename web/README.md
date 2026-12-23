# Styles, scripts, fonts and pictures

`make.py` writes `search.js`, `results-data.js` and `style.css`, the last one from the files in
`styles/`. The other scripts are written by hand. `fonts/` holds Geist Serif, Roboto and IBM Plex
Mono with their licences, and `tools/logo.py` draws the marks in `logo/`.

## Pictures

The pictures of Saturn and Mars come from NASA's Jet Propulsion Laboratory, whose
[policy](https://www.jpl.nasa.gov/jpl-image-use-policy/) lets anyone use them with a credit line and
no claim that NASA endorses anything.

- `img/saturn-*` and `img/card.jpg` are cut from
  [PIA17172](https://photojournal.jpl.nasa.gov/catalog/PIA17172), NASA/JPL-Caltech/SSI. Earth is the
  dot at 5525, 2529 of the original.
- `img/mars-survey-*` are cut from
  [PIA25218](https://photojournal.jpl.nasa.gov/catalog/PIA25218), NASA/JPL-Caltech.
- `img/mars-map-*.avif` is the
  [Viking colour mosaic](https://trek.nasa.gov/mars/) of NASA, JPL and USGS, tinted from its
  brightness.
- `img/moon-map-*.avif` is the
  [Clementine mosaic](https://astrogeology.usgs.gov/search/map/moon_clementine_uvvis_global_mosaic_118m)
  of the USGS, in the public domain. The gaps in it are filled from the ground around them.
- `img/terzan-*` are cut from [weic2611a](https://esawebb.org/images/weic2611a/), which ESA/Webb
  shares under CC BY 4.0. The full credit has to stand on the page.
- `img/peacoq-*` are cut from
  [PIA25260](https://photojournal.jpl.nasa.gov/catalog/PIA25260),
  NASA/JPL-Caltech. The white ground is taken out.
- `img/stars.bin` holds the 5,023 stars brighter than magnitude 6 in the
  [Yale Bright Star Catalogue](http://tdc-www.harvard.edu/catalogs/bsc5.html).

`film/` is cut from Pexels videos under the [Pexels licence](https://www.pexels.com/license/).
`film/credits.json` names the maker and the page of each film and picture, and `{{by NAME}}` puts
the credit into the corner of the picture.
