# Build the static browser version into site/ (serve it with any static web server,
# e.g. httpuv::runStaticServer("site") or GitHub Pages).
shinylive::export(appdir = "app", destdir = "site")

# Manual videos and subtitles (made by tools/manual_media.py) are served next to
# the app instead of being packed into site/app.json, which every visitor
# downloads at start-up. The manual refers to them as ../manual/<file>.
if (dir.exists("media/manual")) {
  dir.create("site/manual", showWarnings = FALSE, recursive = TRUE)
  file.copy(list.files("media/manual", full.names = TRUE), "site/manual", overwrite = TRUE)
}
