# CamtrapDP Studio (working name): a browser front end for R2camtrapdp.
# Runs in the browser with webR / shinylive, and in desktop R with shiny::runApp("app").

library(shiny)
library(bslib)
library(leaflet)
library(commonmark)

source("i18n.R", local = TRUE)
source("mapping.R", local = TRUE)
source("field_help.R", local = TRUE)
source("read_data.R", local = TRUE)
source("metadata.R", local = TRUE)
source("taxon.R", local = TRUE)
source("output.R", local = TRUE)

# Shiny's default upload limit is 5 MB, too small for media / observations CSVs.
# Files stay in the browser (webR), so the practical limit is the browser's memory.
options(shiny.maxRequestSize = 500 * 1024^2)

is_webr <- function() grepl("emscripten", R.version$platform, fixed = TRUE)

# The engine is installed at start-up under webR, from the WebAssembly build on
# r-universe (it follows the main branch of R2camtrapdp). In desktop R, the
# installed package is used. The package name is kept in a variable so that
# shinylive::export() does not try to bundle the locally installed copy.
ENGINE <- "R2camtrapdp"
ENGINE_REPOS <- c("https://kfukasawa37.r-universe.dev", "https://repo.r-wasm.org")

load_engine <- function() {
  # Use find.package(), not requireNamespace(): under shinylive, a failed
  # requireNamespace() auto-installs the (older) CRAN build from repo.r-wasm.org.
  installed <- length(find.package(ENGINE, quiet = TRUE)) > 0
  if (!installed && is_webr()) {
    webr_install <- getExportedValue("webr", "install")
    webr_install(ENGINE, repos = ENGINE_REPOS)
  }
  as.character(utils::packageVersion(ENGINE))
}

# Guess the coordinate columns for the overview map (mapping is done in step 2).
find_col <- function(df, pattern) {
  hit <- grep(pattern, names(df), ignore.case = TRUE, value = TRUE)
  if (length(hit)) hit[1] else NULL
}

# Render a Markdown page from content/<name>_<lang>.md (falls back to English).
# Images referenced as "manual/xxx.png" are served from www/manual/.
render_doc <- function(name, lang) {
  path <- file.path("content", sprintf("%s_%s.md", name, lang))
  if (!file.exists(path)) path <- file.path("content", sprintf("%s_en.md", name))
  txt <- paste(readLines(path, encoding = "UTF-8", warn = FALSE), collapse = "
")
  HTML(commonmark::markdown_html(txt, extensions = TRUE))
}

# R packages loaded in this session (base packages are covered by R itself),
# with version and licence as given in their DESCRIPTION.
loaded_packages <- function() {
  # The engine is listed once installed, even before step 2 loads it.
  pk <- sort(union(loadedNamespaces(), basename(find.package(ENGINE, quiet = TRUE))))
  info <- lapply(pk, function(p) {
    d <- suppressWarnings(utils::packageDescription(p))
    if (!is.list(d) || identical(d$Priority, "base")) return(NULL)
    data.frame(package = p, version = d$Version,
               license = if (is.null(d$License)) "" else d$License)
  })
  do.call(rbind, info)
}

third_party_ui <- function(t) {
  pk <- loaded_packages()
  link <- function(text, href) tags$a(href = href, target = "_blank", text)
  tagList(
    p(class = "small", t("third_party_note")),
    tags$table(class = "table table-sm small mb-2",
      tags$tbody(
        tags$tr(tags$th(t("tp_platform")),
                tags$td(link("webR", "https://docs.r-wasm.org/webr/latest/"), " / ",
                        link("shinylive", "https://posit-dev.github.io/r-shinylive/"), " / ",
                        link(R.version.string, "https://www.r-project.org/Licenses/"))),
        tags$tr(tags$th(t("tp_map")),
                tags$td(link("地理院タイル（国土地理院）/ GSI tiles",
                             "https://maps.gsi.go.jp/development/ichiran.html"))))),
    tags$table(class = "table table-sm table-striped small mb-0",
      tags$thead(tags$tr(tags$th(t("tp_package")), tags$th(t("tp_version")),
                         tags$th(t("tp_license")))),
      tags$tbody(lapply(seq_len(nrow(pk)), function(i)
        tags$tr(tags$td(pk$package[i]), tags$td(pk$version[i]), tags$td(pk$license[i])))))
  )
}

# News: content/news_<lang>.md, one item per "## date | heading" (newest first),
# shown as a timeline.
render_news <- function(lang) {
  path <- file.path("content", sprintf("news_%s.md", lang))
  if (!file.exists(path)) path <- file.path("content", "news_en.md")
  txt <- paste(readLines(path, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  txt <- strsplit(gsub("(?s)<!--.*?-->", "", txt, perl = TRUE), "\n")[[1]]
  starts <- grep("^## ", txt)
  ends <- c(starts[-1] - 1, length(txt))
  items <- lapply(seq_along(starts), function(i) {
    head <- trimws(sub("^## ", "", txt[starts[i]]))
    parts <- strsplit(head, "\\|")[[1]]
    date <- trimws(parts[1])
    title <- trimws(paste(parts[-1], collapse = "|"))
    body <- if (ends[i] > starts[i]) paste(txt[(starts[i] + 1):ends[i]], collapse = "\n") else ""
    div(class = "ctdp-news-item",
        div(class = "ctdp-news-date", date),
        div(class = "ctdp-news-title", title),
        HTML(commonmark::markdown_html(body, extensions = TRUE)))
  })
  div(class = "ctdp-news", items)
}

APP_VERSION <- "0.1.0 (development)"

GSI_TILES <- c(
  std   = "https://cyberjapandata.gsi.go.jp/xyz/std/{z}/{x}/{y}.png",
  pale  = "https://cyberjapandata.gsi.go.jp/xyz/pale/{z}/{x}/{y}.png",
  photo = "https://cyberjapandata.gsi.go.jp/xyz/seamlessphoto/{z}/{x}/{y}.jpg"
)
GSI_ATTRIBUTION <- paste0("<a href='https://maps.gsi.go.jp/development/ichiran.html' ",
                          "target='_blank'>地理院タイル</a>")

# Colours shared with the Snapshot Japan app (Sandstone theme).
COL <- list(navbar = "#3E3F3A", green = "#006400", red = "#cc0000",
            yellow = "#fdb515", blue = "#00485e", lightblue = "#9ae6fe",
            beige = "#DFD7CA")

# Downloads (downloadButton / downloadHandler): under shinylive, following the
# download link does not save the file in the browser, although the file itself
# is served. So the link is fetched and saved from a blob URL instead. This also
# works in desktop R.
DOWNLOAD_JS <- "
document.addEventListener('click', async function (e) {
  const a = e.target.closest('a.shiny-download-link');
  if (!a || a.classList.contains('disabled')) return;
  e.preventDefault(); e.stopPropagation();
  try {
    const r = await fetch(a.href);
    if (!r.ok) throw new Error('HTTP ' + r.status);
    const cd = r.headers.get('content-disposition') || '';
    const m = /filename\\*=UTF-8''([^;]+)/i.exec(cd) || /filename=\"?([^\";]+)\"?/i.exec(cd);
    const name = m ? decodeURIComponent(m[1]) : (a.getAttribute('download') || 'download');
    const url = URL.createObjectURL(await r.blob());
    const tmp = document.createElement('a');
    tmp.href = url; tmp.download = name; document.body.appendChild(tmp); tmp.click(); tmp.remove();
    setTimeout(function () { URL.revokeObjectURL(url); }, 30000);
  } catch (err) {
    alert('保存できませんでした。入力が変わった場合は、もう一度「検証する」を押してください。\\n' +
          'Could not save. If the input changed, press Check again. (' + err.message + ')');
  }
}, true);
"

# Upload bars of step 1: Shiny shows "Upload complete" once the file has
# arrived; the app then reads it and reports here, so the bar turns green with
# the number of rows (or red if the file could not be read). Choosing another
# file resets the colour.
UPLOAD_JS <- "
Shiny.addCustomMessageHandler('ctdp_upload', function (m) {
  const show = function () {
    const bar = document.querySelector('#' + m.id + '_progress .progress-bar');
    if (!bar) return;
    bar.classList.remove('bg-success', 'bg-danger', 'progress-bar-danger');
    bar.classList.add(m.ok ? 'bg-success' : 'bg-danger');
    bar.style.width = '100%';
    bar.textContent = m.text;
    bar.closest('.shiny-file-input-progress').style.visibility = 'visible';
  };
  show();
  setTimeout(show, 300);  // after Shiny's own 'Upload complete'
});
Shiny.addCustomMessageHandler('ctdp_scroll_top', function () { window.scrollTo({top: 0}); });
document.addEventListener('change', function (e) {
  if (e.target.type !== 'file' || !e.target.id) return;
  const bar = document.querySelector('#' + e.target.id + '_progress .progress-bar');
  if (bar) bar.classList.remove('bg-success', 'bg-danger');
}, true);
"

ui <- page_navbar(
  title = "CamtrapDP Studio",
  id = "steps",
  theme = bs_theme(version = 5, bootswatch = "sandstone") |>
    bs_add_rules(c(
      ".ctdp-doc { max-width: 960px; }",
      ".ctdp-doc img, .ctdp-doc video { max-width: 100%; border: 1px solid #DFD7CA; border-radius: .375rem; margin: .5rem 0 1rem; }",
      ".ctdp-doc h1 { font-size: 1.8rem; margin-bottom: 1rem; }",
      ".ctdp-doc h2 { font-size: 1.35rem; margin-top: 2rem; padding-bottom: .3rem; border-bottom: 2px solid #DFD7CA; }",
      ".ctdp-doc h3 { font-size: 1.1rem; margin-top: 1.25rem; }",
      ".ctdp-doc table { margin-bottom: 1rem; } .ctdp-doc th, .ctdp-doc td { padding: .25rem .6rem; border-bottom: 1px solid #DFD7CA; }",
      ".ctdp-preview { overflow-x: auto; font-size: .85rem; } .ctdp-preview td, .ctdp-preview th { white-space: nowrap; }",
      ".ctdp-doc blockquote { border-left: 4px solid #fdb515; padding: .25rem 1rem; background: #fbf8f1; }",
      ".ctdp-field { cursor: help; border-bottom: 1px dotted #8e8c84; }",
      ".ctdp-info { color: #00485e; font-weight: normal; }",
      ".ctdp-news { border-left: 3px solid #DFD7CA; margin-left: .5rem; padding-left: 1.5rem; }",
      ".ctdp-news-item { position: relative; margin-bottom: 1.5rem; }",
      ".ctdp-news-item::before { content: ''; position: absolute; left: -2.05rem; top: .3rem; width: .9rem; height: .9rem; border-radius: 50%; background: #006400; border: 2px solid #fff; }",
      ".ctdp-news-date { font-size: .85rem; color: #8e8c84; }",
      ".ctdp-news-title { font-weight: 600; font-size: 1.05rem; margin-bottom: .25rem; }",
      ".ctdp-news-item p { margin-bottom: .4rem; }",
      ".tooltip-inner { max-width: 360px; text-align: left; text-transform: none; font-weight: normal; }",
      ".ctdp-step-mark { margin-right: .3rem; font-size: 1.15em; line-height: 1; }",
      ".ctdp-step-mark.done { color: #8fd98f; } .ctdp-step-mark.todo { opacity: .55; }",
      ".shiny-file-input-progress .progress-bar.bg-success, .shiny-file-input-progress .progress-bar.bg-danger { color: #fff; }"
    )),
  navbar_options = navbar_options(bg = COL$navbar, theme = "dark"),
  fillable = FALSE,
  header = tagList(tags$script(HTML(DOWNLOAD_JS)), tags$script(HTML(UPLOAD_JS)),
                   div(class = "container-fluid mt-3", uiOutput("engine_status"))),
  nav_panel(value = "s0", title = textOutput("t_step0", inline = TRUE),
    layout_columns(
      col_widths = c(7, 5),
      card(card_header(textOutput("t_news", inline = TRUE)),
           div(class = "py-2", uiOutput("p_news"))),
      card(card_header(textOutput("t_app_info", inline = TRUE)),
           div(class = "ctdp-doc", uiOutput("p_about")))
    )
  ),
  nav_panel(value = "s1", title = uiOutput("t_step1", inline = TRUE),
    layout_columns(
      col_widths = c(4, 8),
      card(
        card_header(textOutput("t_input_files", inline = TRUE)),
        # Inputs are static; only their labels follow the language, so that a
        # language switch does not reset the chosen files.
        fileInput("f_dep", textOutput("t_file_dep", inline = TRUE), accept = INPUT_ACCEPT,
                  buttonLabel = textOutput("t_browse1", inline = TRUE), placeholder = ""),
        uiOutput("sheet_ui_dep"),
        fileInput("f_obs", textOutput("t_file_obs", inline = TRUE), accept = INPUT_ACCEPT,
                  buttonLabel = textOutput("t_browse3", inline = TRUE), placeholder = ""),
        uiOutput("sheet_ui_obs"),
        checkboxInput("media_same", textOutput("t_media_same", inline = TRUE), value = FALSE),
        conditionalPanel("!input.media_same",
          fileInput("f_media", textOutput("t_file_media", inline = TRUE), accept = INPUT_ACCEPT,
                    buttonLabel = textOutput("t_browse2", inline = TRUE), placeholder = ""),
          uiOutput("sheet_ui_media")),
        uiOutput("next1_ui"),
        card_footer(class = "small text-muted", textOutput("t_privacy", inline = TRUE))
      ),
      card(
        full_screen = TRUE,
        card_header(textOutput("t_map", inline = TRUE)),
        leafletOutput("dep_map", height = 380)
      )
    ),
    layout_columns(
      col_widths = c(3, 3, 3, 3),
      value_box(title = textOutput("t_n_dep", inline = TRUE), value = textOutput("n_dep"),
                theme = value_box_theme(bg = COL$green, fg = "white")),
      value_box(title = textOutput("t_n_media", inline = TRUE), value = textOutput("n_media"),
                theme = value_box_theme(bg = COL$blue, fg = "white")),
      value_box(title = textOutput("t_n_obs", inline = TRUE), value = textOutput("n_obs"),
                theme = value_box_theme(bg = COL$yellow, fg = COL$navbar)),
      value_box(title = textOutput("t_n_sites", inline = TRUE), value = textOutput("n_sites"),
                theme = value_box_theme(bg = COL$beige, fg = COL$navbar))
    ),
    navset_card_tab(
      id = "preview",
      title = textOutput("t_preview", inline = TRUE),
      nav_panel("deployments", div(class = "ctdp-preview", tableOutput("head_dep"))),
      nav_panel("media", div(class = "ctdp-preview", tableOutput("head_media"))),
      nav_panel("observations", div(class = "ctdp-preview", tableOutput("head_obs")))
    )
  ),
  nav_panel(value = "s2", title = uiOutput("t_step2", inline = TRUE),
    card(
      card_header(textOutput("t_step2_title", inline = TRUE)),
      layout_columns(
        col_widths = c(4, 4, 4),
        selectInput("ctdp_version", textOutput("t_camtrapdp_version", inline = TRUE),
                    choices = FLAVOR_CHOICES, selected = "1.0.2"),
        selectInput("tz", textOutput("t_timezone", inline = TRUE),
                    choices = TIMEZONES, selected = "Asia/Tokyo"),
        div(uiOutput("join_sep_ui"))
      ),
      p(class = "small text-muted mb-0", textOutput("t_step2_help", inline = TRUE))
    ),
    navset_card_tab(
      id = "map_tabs",
      nav_panel(value = "dep", "deployments", uiOutput("map_dep")),
      nav_panel(value = "media", "media", uiOutput("map_media")),
      nav_panel(value = "obs", "observations", uiOutput("map_obs"))
    ),
    uiOutput("next2_ui")
  ),
  nav_panel(value = "s3", title = uiOutput("t_step3", inline = TRUE),
    p(class = "small text-muted", textOutput("t_md_help", inline = TRUE)),
    layout_columns(
      col_widths = c(8, 4),
      uiOutput("md_form"),
      div(
        card(card_header(textOutput("t_md_status", inline = TRUE)), uiOutput("md_status")),
        uiOutput("next3_ui"),
        card(card_header(textOutput("t_md_auto", inline = TRUE)), uiOutput("md_auto")),
        accordion(open = FALSE,
          accordion_panel(textOutput("t_md_preview", inline = TRUE), value = "md_preview",
                          tags$pre(class = "small mb-0", textOutput("md_json"))))
      )
    )
  ),
  nav_panel(value = "s4", title = uiOutput("t_step4", inline = TRUE), uiOutput("p_step4")),
  nav_panel(value = "s5", title = uiOutput("t_step5", inline = TRUE), uiOutput("p_step5")),
  nav_panel(value = "s6", title = textOutput("t_step6", inline = TRUE),
            div(class = "container-lg py-3 ctdp-doc", uiOutput("p_step6"))),
  nav_panel(value = "s7", title = textOutput("t_step7", inline = TRUE),
            div(class = "container-lg py-3 ctdp-doc", uiOutput("p_step7"))),
  nav_panel(value = "s8", title = textOutput("t_step8", inline = TRUE),
            div(class = "container-lg py-3 ctdp-doc", uiOutput("p_step8"))),
  nav_spacer(),
  nav_item(radioButtons("lang", NULL, choices = LANGS, selected = "ja", inline = TRUE))
)

server <- function(input, output, session) {
  lang <- reactive(input$lang %||% "ja")
  t <- function(key) tr(key, lang())

  # ---- engine ---------------------------------------------------------------
  engine <- reactiveVal(list(state = "loading"))
  session$onFlushed(function() {
    res <- tryCatch(list(state = "ready", version = load_engine()),
                    error = function(e) list(state = "failed", error = conditionMessage(e)))
    engine(res)
  }, once = TRUE)

  output$engine_status <- renderUI({
    e <- engine()
    switch(e$state,
      loading = div(class = "alert alert-info py-2", t("engine_loading")),
      ready   = div(class = "alert alert-success py-2", sprintf(t("engine_ready"), e$version)),
      failed  = div(class = "alert alert-danger py-2", sprintf(t("engine_failed"), e$error)))
  })

  # ---- translated labels ------------------------------------------------------
  for (k in c(paste0("step", c(0, 6:8)), "news", "app_info", "input_files", "map", "n_dep", "n_media", "n_obs",
              "n_sites", "preview")) local({
    key <- k
    output[[paste0("t_", key)]] <- renderText(t(key))
  })
  output$t_privacy <- renderText(t("privacy_note"))

  for (k in c("camtrapdp_version", "file_dep", "file_media", "file_obs", "media_same")) local({
    key <- k
    output[[paste0("t_", key)]] <- renderText(t(key))
  })
  for (i in 1:3) local({
    output[[paste0("t_browse", i)]] <- renderText(t("browse"))
  })

  # ---- data -------------------------------------------------------------------
  # A table is read from its file (and, for Excel, the chosen sheet). The media
  # table can also come from the observations file ("same file" box).
  data <- reactiveValues(dep = NULL, media = NULL, obs = NULL)
  sheets <- reactiveValues(dep = NULL, media = NULL, obs = NULL)
  fail <- function(e) {
    showNotification(paste(t("read_error"), conditionMessage(e)), type = "error",
                     duration = NULL)
    NULL
  }
  file_table <- list()
  for (sl in names(RESOURCES)) local({
    slot <- sl
    fid <- paste0("f_", slot)
    sid <- paste0("sheet_", slot)
    observeEvent(input[[fid]], {
      f <- input[[fid]]
      sheets[[slot]] <- if (is_excel(f$name)) tryCatch(excel_sheets(f$datapath), error = fail)
    })
    # The sheet list is shown greyed out until an Excel file is chosen.
    output[[paste0("sheet_ui_", slot)]] <- renderUI({
      sh <- sheets[[slot]]
      if (!length(sh)) {
        f <- input[[fid]]
        return(div(class = "form-group shiny-input-container mb-3",
          tags$label(class = "control-label text-muted", t("sheet")),
          tags$select(class = "form-select", disabled = NA,
                      tags$option(if (is.null(f)) "—" else t("sheet_csv")))))
      }
      sel <- isolate(input[[sid]])
      if (is.null(sel) || !sel %in% sh) sel <- guess_sheet(sh, slot)
      selectInput(sid, t("sheet"), choices = sh, selected = sel)
    })
    # Bar text: kept (state and rows) so that it follows a language switch.
    last <- reactiveVal(NULL)
    send <- function(st) {
      text <- if (st$ok) sprintf(t("upload_done"), format(st$n, big.mark = ",")) else t("upload_failed")
      session$sendCustomMessage("ctdp_upload", list(id = fid, ok = st$ok, text = text))
    }
    report <- function(ok, n = NA) {
      st <- list(ok = ok, n = n)
      last(st)
      send(st)
    }
    observeEvent(lang(), {
      st <- last()
      if (!is.null(st)) send(st)
    }, ignoreInit = TRUE)
    file_table[[slot]] <<- reactive({
      f <- input[[fid]]
      if (is.null(f)) return(NULL)
      sheet <- NULL
      if (is_excel(f$name)) {
        sh <- sheets[[slot]]
        if (!length(sh)) return(NULL)
        sheet <- input[[sid]]
        if (is.null(sheet) || !sheet %in% sh) sheet <- guess_sheet(sh, slot)
      }
      df <- tryCatch(read_input(f, sheet), error = fail)
      isolate(if (is.null(df)) report(FALSE) else report(TRUE, nrow(df)))
      df
    })
  })
  observe(data$dep <- file_table$dep())
  observe(data$obs <- file_table$obs())
  observe(data$media <- if (isTRUE(input$media_same)) file_table$obs() else file_table$media())

  all_loaded <- reactive(!is.null(data$dep) && !is.null(data$obs) && !is.null(data$media))
  output$next1_ui <- renderUI({
    ok <- all_loaded()
    btn <- actionButton("next1", sprintf(t("next_step"), t("step2")), class = "btn-primary w-100",
                        icon = icon("arrow-right"))
    if (!ok) btn <- tagAppendAttributes(btn, disabled = NA)
    div(class = "mt-2", btn,
      if (!ok) div(class = "small text-muted mt-1", t("next_need_files")))
  })
  observeEvent(input$next1, {
    nav_select("steps", "s2")
    session$sendCustomMessage("ctdp_scroll_top", list())
  })

  n_or_dash <- function(df) if (is.null(df)) "—" else format(nrow(df), big.mark = ",")
  output$n_dep <- renderText(n_or_dash(data$dep))
  output$n_media <- renderText(n_or_dash(data$media))
  output$n_obs <- renderText(n_or_dash(data$obs))

  coords <- reactive({
    df <- data$dep
    if (is.null(df)) return(NULL)
    lat <- find_col(df, "^(lat|latitude|緯度)$")
    lon <- find_col(df, "^(lon|lng|long|longitude|経度)$")
    if (is.null(lat) || is.null(lon)) return(NULL)
    xy <- data.frame(lat = suppressWarnings(as.numeric(df[[lat]])),
                     lon = suppressWarnings(as.numeric(df[[lon]])))
    unique(xy[stats::complete.cases(xy), , drop = FALSE])
  })
  output$n_sites <- renderText({
    xy <- coords()
    if (is.null(xy)) "—" else format(nrow(xy), big.mark = ",")
  })

  # Base maps: GSI tiles (Geospatial Information Authority of Japan). No API key
  # is needed; the source must be shown. Detailed zoom levels cover Japan only.
  output$dep_map <- renderLeaflet({
    groups <- c(t("map_std"), t("map_pale"), t("map_photo"))
    m <- leaflet() |> setView(lng = 135, lat = 35, zoom = 4)
    for (i in seq_along(GSI_TILES)) {
      m <- m |> addTiles(urlTemplate = GSI_TILES[[i]], group = groups[i],
                         attribution = GSI_ATTRIBUTION,
                         options = tileOptions(maxNativeZoom = 18, maxZoom = 19))
    }
    m |> addLayersControl(baseGroups = groups,
                          options = layersControlOptions(collapsed = FALSE))
  })
  # Re-run after a language switch too, since the map (with its layer names) is
  # rebuilt then.
  observe({
    lang()
    xy <- coords()
    proxy <- leafletProxy("dep_map") |> clearMarkers()
    if (!is.null(xy) && nrow(xy)) {
      proxy |>
        addCircleMarkers(lng = xy$lon, lat = xy$lat, radius = 6, color = "white",
                         weight = 1.5, fillColor = COL$green, fillOpacity = 0.9) |>
        fitBounds(min(xy$lon), min(xy$lat), max(xy$lon), max(xy$lat))
    }
  })

  head_or_note <- function(df) {
    if (is.null(df)) return(data.frame(` ` = t("no_file"), check.names = FALSE))
    utils::head(df, 10)
  }
  output$head_dep <- renderTable(head_or_note(data$dep))
  output$head_media <- renderTable(head_or_note(data$media))
  output$head_obs <- renderTable(head_or_note(data$obs))

  # ---- manual and terms ---------------------------------------------------------
  output$p_news <- renderUI(render_news(lang()))
  output$p_about <- renderUI(tagList(
    render_doc("about", lang()),
    tags$table(class = "small text-muted mt-2",
      tags$tr(tags$td(class = "pe-3", t("app_version")), tags$td(APP_VERSION)),
      tags$tr(tags$td(class = "pe-3", t("engine_version")),
              tags$td(if (engine()$state == "ready") paste("R2camtrapdp", engine()$version) else "—"))),
    accordion(open = FALSE, class = "mt-3",
      accordion_panel(t("third_party"), value = "third_party",
                      { engine(); third_party_ui(t) }))
  ))
  output$p_step6 <- renderUI(render_doc("manual", lang()))
  output$p_step7 <- renderUI(render_doc("terms", lang()))
  output$p_step8 <- renderUI(render_doc("download", lang()))

  # ---- step 2: column mapping --------------------------------------------------
  for (k in c("step2_title", "step2_help", "timezone")) local({
    key <- k
    output[[paste0("t_", key)]] <- renderText(t(key))
  })
  output$join_sep_ui <- renderUI({
    seps <- JOIN_SEPS
    names(seps) <- c("「_」", "「-」", "「.」", t("join_sep_none"))
    tagList(
      radioButtons("join_sep", t("join_sep"), choices = seps, inline = TRUE,
                   selected = isolate(input$join_sep) %||% "_"),
      div(class = "small text-muted", style = "margin-top: -.5rem;", t("join_sep_help")))
  })
  built <- reactiveValues(dep = NULL, media = NULL, obs = NULL)
  all_built <- reactive(!is.null(built$dep) && !is.null(built$media) && !is.null(built$obs))
  # Once all three tables are converted, a button leads on to step 3.
  output$next2_ui <- renderUI({
    req(all_built())
    div(class = "d-flex justify-content-end mb-4",
      actionButton("next2", sprintf(t("next_step"), t("step3")), class = "btn-primary btn-lg",
                   icon = icon("arrow-right")))
  })
  observeEvent(input$next2, {
    nav_select("steps", "s3")
    session$sendCustomMessage("ctdp_scroll_top", list())
  })
  # A table converted under another Camtrap DP version no longer fits: clear
  # the results (the mapping itself is kept). Runs before the per-table
  # observers below, which clear each table.
  observeEvent(input$ctdp_version, {
    if (!is.null(built$dep) || !is.null(built$media) || !is.null(built$obs)) {
      showNotification(t("version_changed"), type = "warning", duration = 10)
    }
  }, ignoreInit = TRUE, priority = 10)
  for (tb in names(RESOURCES)) local({
    tbl <- tb
    output[[paste0("map_", tbl)]] <- renderUI({
      if (engine()$state != "ready") return(p(class = "text-muted", t("engine_loading")))
      df <- data[[tbl]]
      if (is.null(df)) return(p(class = "text-muted", t("load_file_first")))
      fields <- tryCatch(table_fields(tbl, input$ctdp_version),
                         error = function(e) structure(list(), error = conditionMessage(e)))
      if (!is.null(attr(fields, "error"))) {
        return(div(class = "alert alert-warning", sprintf(t("schema_failed"), attr(fields, "error"))))
      }
      cols <- names(df)
      sch <- tryCatch(load_schema(input$ctdp_version, tbl), error = function(e) NULL)
      rows <- function(sub) lapply(seq_len(nrow(sub)), function(i)
        mapping_row(tbl, sub$field[i], sub$required[i], cols, lang(), input, sch))
      tagList(
        layout_columns(col_widths = c(4, 5, 3), class = "small text-muted border-bottom mb-2",
                       t("col_field"), t("col_columns"), t("col_constant")),
        rows(fields[fields$required, ]),
        accordion(open = FALSE, class = "my-2",
          accordion_panel(t("optional_fields"), rows(fields[!fields$required, ]))),
        uiOutput(paste0("values_", tbl)),
        actionButton(paste0("convert_", tbl), t("convert_table"), class = "btn-primary"),
        div(class = "mt-3", uiOutput(paste0("result_", tbl)))
      )
    })
    # Allowed values (enum) of this table's fields, from the schema of the
    # chosen Camtrap DP version.
    enums <- reactive({
      req(engine()$state == "ready")
      tryCatch(schema_enums(load_schema(input$ctdp_version, tbl)),
               error = function(e) structure(list(), error = conditionMessage(e)))
    })
    output[[paste0("values_", tbl)]] <- renderUI({
      df <- data[[tbl]]
      req(df, engine()$state == "ready")
      en <- enums()
      if (!is.null(attr(en, "error"))) {
        return(div(class = "alert alert-warning small mt-3",
                   sprintf(t("schema_failed"), attr(en, "error"))))
      }
      fields <- intersect(table_fields(tbl, input$ctdp_version)$field, names(en))
      panels <- list()
      for (f in fields) {
        cols <- input[[map_id(tbl, f, "cols")]]
        cols <- intersect(cols, names(df))
        if (!can_replace(f, cols)) next
        vals <- distinct_values(field_value(df, cols, NULL, f))
        body <- if (length(vals) > MAX_DISTINCT) {
          p(class = "small text-muted", sprintf(t("too_many_values"), length(vals), MAX_DISTINCT))
        } else {
          value_rows(tbl, f, vals, en[[f]], lang(), input)
        }
        panels[[length(panels) + 1]] <- accordion_panel(
          sprintf(t("replace_values_for"), field_label(f, lang()), paste(cols, collapse = " + ")), body)
      }
      if (!length(panels)) return(NULL)
      tagList(
        h6(class = "mt-3", t("replace_values")),
        p(class = "small text-muted", t("replace_values_help")),
        do.call(accordion, c(list(open = FALSE, class = "mb-3"), panels))
      )
    })

    result <- reactiveVal(NULL)
    observeEvent(input$ctdp_version, {
      result(NULL)
      built[[tbl]] <- NULL
    }, ignoreInit = TRUE)
    # A second conversion replaces the first: ask before overwriting.
    observeEvent(input[[paste0("convert_", tbl)]], {
      if (is.null(built[[tbl]])) return(convert())
      showModal(modalDialog(
        title = t("overwrite_title"), t("overwrite_body"), easyClose = TRUE,
        footer = tagList(modalButton(t("cancel")),
                         actionButton(paste0("convert_ok_", tbl), t("overwrite_ok"),
                                      class = "btn-danger"))))
    })
    observeEvent(input[[paste0("convert_ok_", tbl)]], {
      removeModal()
      convert()
    })
    convert <- function() {
      warns <- character(0)
      res <- tryCatch(
        withCallingHandlers({
          out <- convert_table(tbl, input$ctdp_version, data[[tbl]], input, input$tz,
                               input$join_sep %||% "_", lang())
          warns <- c(warns, out$messages, id_warnings(out$value, lang()))
          list(ok = TRUE, value = out$value)
        }, warning = function(w) {
          warns <<- c(warns, conditionMessage(w))
          invokeRestart("muffleWarning")
        }),
        error = function(e) list(ok = FALSE, error = conditionMessage(e)))
      res$warnings <- unique(warns)
      built[[tbl]] <- if (isTRUE(res$ok)) res$value else NULL
      result(res)
    }
    output[[paste0("result_", tbl)]] <- renderUI({
      res <- result()
      if (is.null(res)) return(NULL)
      if (!isTRUE(res$ok)) {
        return(div(class = "alert alert-danger", strong(t("convert_failed")), br(), res$error))
      }
      v <- as_display_table(res$value)
      tagList(
        div(class = "alert alert-success", sprintf(t("convert_ok"), nrow(v), ncol(v))),
        if (length(res$warnings)) div(class = "alert alert-warning",
          strong(t("convert_warnings")), tags$ul(lapply(res$warnings, tags$li))),
        div(class = "ctdp-preview", renderTable(utils::head(v, 5)))
      )
    })
  })

  # ---- step 3: metadata ---------------------------------------------------------
  for (k in c("md_help", "md_status", "md_auto", "md_preview")) local({
    key <- k
    output[[paste0("t_", key)]] <- renderText(t(key))
  })
  profile <- reactive({
    tryCatch(load_profile(input$ctdp_version),
             error = function(e) structure(list(), error = conditionMessage(e)))
  })
  # Step 4 (taxa) is defined in taxon.R; its taxonomic coverage is shown here.
  tx <- taxon_server(input, output, session, built, t, lang, profile, data)
  n_contrib <- reactiveVal(1)
  observeEvent(input$md_c_add, n_contrib(n_contrib() + 1))
  observeEvent(input$md_c_remove, if (n_contrib() > 1) n_contrib(n_contrib() - 1))
  output$md_form <- renderUI({
    prof <- profile()
    if (!is.null(attr(prof, "error"))) {
      return(div(class = "alert alert-warning", sprintf(t("schema_failed"), attr(prof, "error"))))
    }
    metadata_form(input, lang(), prof, n_contrib())
  })
  metadata <- reactive({
    prof <- profile()
    req(is.null(attr(prof, "error")), !is.null(input$md_proj_title))
    collect_metadata(input, n_contrib(), prof)
  })
  coverage <- reactive(coverage_from_deployments(built$dep))
  contrib_problems <- reactive(contributor_problems(input, n_contrib()))
  output$md_c_template <- downloadHandler(
    filename = "contributors.csv",
    content = function(file) utils::write.csv(CONTRIB_TEMPLATE, file, row.names = FALSE)
  )
  import_msg <- reactiveVal(NULL)
  output$md_c_import_msg <- renderUI(import_msg())
  observeEvent(input$md_c_file, {
    f <- input$md_c_file
    res <- tryCatch({
      sheet <- if (is_excel(f$name)) {
        sh <- excel_sheets(f$datapath)
        hit <- sh[tolower(sh) %in% tolower(CONTRIB_SHEETS)]
        if (length(hit)) hit[1] else sh[1]
      }
      out <- parse_contributors(read_input(f, sheet), profile_enum(profile(), c("contributors", "role")))
      out$source <- if (is.null(sheet)) f$name else paste0(f$name, " / ", sheet)
      out
    }, error = function(e) list(error_text = conditionMessage(e)))
    if (!is.null(res$error) || !is.null(res$error_text)) {
      msg <- if (!is.null(res$error)) t(res$error) else paste(t("read_error"), res$error_text)
      import_msg(div(class = "alert alert-danger small py-1 mb-0", msg))
      return()
    }
    rows <- res$rows
    n_contrib(nrow(rows))
    # The form is re-rendered for the new number of rows; fill it in once the
    # new inputs have reached the browser.
    session$onFlushed(function() {
      for (i in seq_len(nrow(rows))) {
        id <- function(x) sprintf("md_c%d_%s", i, x)
        for (fld in c("title", "email", "org", "path")) updateTextInput(session, id(fld), value = rows[[fld]][i])
        updateSelectInput(session, id("role"), selected = rows$role[i])
      }
    }, once = TRUE)
    import_msg(div(class = "alert alert-success small py-1 mb-0",
      sprintf(t("md_c_imported"), nrow(rows), res$source),
      if (length(res$bad_roles)) div(sprintf(t("md_c_bad_role"), paste(res$bad_roles, collapse = ", ")))))
  })
  output$md_c_warn <- renderUI({
    pr <- contrib_problems()
    if (!nrow(pr)) return(NULL)
    div(class = "text-danger small mb-2",
      lapply(seq_len(nrow(pr)), function(i) div(sprintf(t("md_c_roman"), pr$row[i],
        t(if (pr$field[i] == "title") "md_c_name" else "md_c_org")))))
  })
  md_status_label <- function(item) {
    key <- switch(item,
      contributors = "md_contributors", spatial = "md_spatial", temporal = "md_temporal",
      taxonomic = "md_taxonomic", "project.title" = "md_proj_title",
      "project.samplingDesign" = "md_design", "project.captureMethod" = "md_capture",
      "project.individualAnimals" = "md_indiv", "project.observationLevel" = "md_level", NULL)
    if (is.null(key)) item else t(key)
  }
  md_status_tab <- reactive({
    prof <- profile()
    req(is.null(attr(prof, "error")))
    metadata_status(metadata(), coverage(), prof, has_taxonomic = length(tx$taxonomic()) > 0,
                    n_problems = nrow(contrib_problems()))
  })
  output$md_status <- renderUI({
    st <- md_status_tab()
    label <- md_status_label
    tags$ul(class = "list-unstyled mb-0 small",
      lapply(seq_len(nrow(st)), function(i) tags$li(class = "mb-1",
        span(class = paste("badge me-2",
                           if (st$fix[i]) "bg-danger" else if (st$ok[i]) "bg-success" else "bg-secondary"),
             if (st$fix[i]) t("md_fix") else if (st$ok[i]) t("md_ok") else t("md_missing")),
        label(st$item[i]))))
  })
  output$md_auto <- renderUI({
    cov <- coverage()
    tags$dl(class = "small mb-0",
      tags$dt(t("md_created")), tags$dd(t("md_created_note")),
      tags$dt(t("md_spatial")), tags$dd(if (is.null(cov$spatial)) t("md_from_dep") else
        sprintf("%.5f, %.5f – %.5f, %.5f", cov$spatial$bbox[2], cov$spatial$bbox[1],
                cov$spatial$bbox[4], cov$spatial$bbox[3])),
      tags$dt(t("md_temporal")), tags$dd(if (is.null(cov$temporal)) t("md_from_dep") else
        paste(cov$temporal$start, "–", cov$temporal$end)),
      tags$dt(t("md_taxonomic")), tags$dd({
        k <- tx$counts()
        if (!length(tx$taxonomic())) t("md_from_step4") else
          sprintf(t("tx_count"), length(tx$taxonomic()), k[["ok"]])
      }))
  })
  output$md_json <- renderText({
    m <- c(metadata(), coverage())
    if (length(tx$taxonomic())) m$taxonomic <- tx$taxonomic()
    jsonlite::toJSON(m, auto_unbox = TRUE, pretty = TRUE, digits = NA)
  })

  # ---- later steps (placeholders) ---------------------------------------------
  # ---- step 5: check and save (output.R) ------------------------------------------
  out <- output_server(input, output, session, built, t, lang, list(
    metadata = metadata, coverage = coverage, status = md_status_tab,
    status_label = md_status_label, contrib_problems = contrib_problems,
    taxonomic = tx$taxonomic, name_map = tx$name_map, counts = tx$counts, profile = profile))

  # ---- progress marks on the step tabs ---------------------------------------
  # Shown once a file is loaded; a step is ticked when:
  #   1 all three tables are loaded,  2 all three tables are converted,
  #   3 the required metadata are filled in without problems,
  #   4 every name has been matched with GBIF (names not found are allowed),
  #   5 the package has been checked without errors (it can be saved).
  safely <- function(expr) isTRUE(tryCatch(expr, error = function(e) FALSE))
  step_done <- reactive(list(
    s1 = all_loaded(),
    s2 = all_built(),
    s3 = safely({
      st <- md_status_tab()
      all(st$ok[st$item != "taxonomic"]) && !any(st$fix) && nrow(contrib_problems()) == 0
    }),
    s4 = safely({ k <- tx$counts(); !is.null(k) && k[["n"]] > 0 && k[["other"]] == 0 }),
    s5 = safely(out$can_save())
  ))
  # Step 3: once the required metadata are in, a button leads on to step 4
  # (shown under the status card, next to the form).
  output$next3_ui <- renderUI({
    req(step_done()$s3)
    div(class = "mb-3",
      actionButton("next3", sprintf(t("next_step"), t("step4")), class = "btn-primary w-100",
                   icon = icon("arrow-right")))
  })
  observeEvent(input$next3, {
    nav_select("steps", "s4")
    session$sendCustomMessage("ctdp_scroll_top", list())
  })

  # Step 4: once every name has been matched, a button leads on to step 5.
  output$next4_ui <- renderUI({
    req(step_done()$s4)
    actionButton("next4", sprintf(t("next_step"), t("step5")), class = "btn-primary",
                 icon = icon("arrow-right"))
  })
  observeEvent(input$next4, {
    nav_select("steps", "s5")
    session$sendCustomMessage("ctdp_scroll_top", list())
  })

  for (i in 1:5) local({
    s <- paste0("s", i)
    key <- paste0("step", i)
    output[[paste0("t_", key)]] <- renderUI({
      started <- !is.null(data$dep) || !is.null(data$media) || !is.null(data$obs)
      if (!started) return(t(key))
      done <- isTRUE(step_done()[[s]])
      tagList(span(class = paste("ctdp-step-mark", if (done) "done" else "todo"),
                   if (done) "☑" else "☐"),
              t(key))
    })
  })
}

shinyApp(ui, server)
