# CamtrapDP Studio (working name)

[日本語](README.ja.md)

CamtrapDP Studio converts camera-trap/acoustic data to [Camtrap DP](https://camtrap-dp.tdwg.org/)
in the web browser, with no R installation needed. It is a front end for the R package
[R2camtrapdp](https://github.com/kfukasawa37/R2camtrapdp), which runs in the browser
with [webR](https://docs.r-wasm.org/webr/latest/) and [shinylive](https://posit-dev.github.io/r-shinylive/).

Status: prototype. Loading data, mapping columns, metadata, taxon matching (GBIF), and validating and saving
as a zip file (steps 1-5) work. Acoustic data (the Camtrap DP bioacoustics extension) are supported on a trial
basis, as the extension has not been released yet.

- Your data stay in your browser. Only scientific names are sent to the GBIF API for taxon matching.
- The user interface is available in Japanese and English. See "6. How to use" in the app.
- Questions and bug reports: [Issues](https://github.com/KanaTerayama/camtrapdp-studio/issues) (English or Japanese).
- License: the program is under the [MIT License](LICENSE). The manual ("How to use": `app/content/manual_*.md`, `app/www/manual/`, `media/manual/`) is under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), except the maps shown in its figures and videos, which are GSI Tiles of the Geospatial Information Authority of Japan and are subject to its terms of use (source: Geospatial Information Authority of Japan, GSI Tiles). The sample data in `tools/sample/` were generated at random and have no ecological meaning.

## How to cite

Please cite both the app and the conversion engine, with the versions you used ([CITATION.cff](CITATION.cff)).

- Terayama K (2026) CamtrapDP Studio. Version 0.1.0. https://github.com/KanaTerayama/camtrapdp-studio
- Terayama K, Fukasawa K (2026) R2camtrapdp: Convert Camera Trap Dataset to 'Camtrap DP'. R package version 2.1.0. https://github.com/kfukasawa37/R2camtrapdp

## Development

```r
# Run in desktop R (needs shiny, bslib, leaflet, commonmark, jsonlite and R2camtrapdp;
# readxl and zip are loaded when needed):
shiny::runApp("app")

# Build the browser version into site/:
source("tools/build.R")
httpuv::runStaticServer("site")
```
