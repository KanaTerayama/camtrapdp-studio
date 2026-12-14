# Step 5: check the package and save it as a zip file (datapackage.json and the
# three CSV files).
#
# The package is put together by the engine (R6_CamtrapDP): the tables of
# step 2 (with the scientific names of step 4), the metadata of step 3 and the
# taxonomic coverage of step 4. The engine then checks the relations between the
# tables and the metadata against the package profile, and writes the files.
# Engine 2.1.0 cannot download schemas and profiles in the browser, so the app
# hands over the copies it already fetched (local schema files, profile JSON).
# Spatial and temporal coverage come from the app (coverage_from_deployments()),
# which writes them in GeoJSON order (longitude, latitude).

I18N <- c(I18N, list(
  out_help         = c(ja = "これまでの入力からデータパッケージ（datapackage.json と 3 つの CSV）を作り、Camtrap DP の規則に合っているかを検証します。エラーがなければ zip ファイルで保存できます。",
                       en = "Builds the data package (datapackage.json and three CSV files) from the previous steps and checks it against Camtrap DP. If there are no errors, it can be saved as a zip file."),
  out_check        = c(ja = "検証する", en = "Check"),
  out_checking     = c(ja = "データパッケージを作って検証しています", en = "Building and checking the data package"),
  out_save         = c(ja = "zip ファイルで保存", en = "Save as zip"),
  out_not_checked  = c(ja = "「検証する」を押してください。", en = "Press \"Check\"."),
  out_stale        = c(ja = "検証した後に入力が変わりました。もう一度「検証する」を押してください。",
                       en = "The input changed after the check. Press \"Check\" again."),
  out_ready        = c(ja = "エラーはありません。保存できます。", en = "No errors. The package can be saved."),
  out_blocked      = c(ja = "エラーを直してから、もう一度「検証する」を押してください。", en = "Fix the errors, then press \"Check\" again."),
  out_checklist    = c(ja = "確認項目", en = "Checklist"),
  out_issues       = c(ja = "検証で見つかった問題", en = "Issues found"),
  out_no_issues    = c(ja = "問題は見つかりませんでした。", en = "No issues found."),
  out_more_issues  = c(ja = "ほか %d 件", en = "and %d more"),
  out_table        = c(ja = "表「%s」", en = "Table \"%s\""),
  out_table_ok     = c(ja = "変換済み（%d 行）", en = "Converted (%d rows)"),
  out_table_missing = c(ja = "「2. 列の対応付け」で変換してください", en = "Convert it in \"2. Map columns\""),
  out_metadata     = c(ja = "メタデータ（必須項目）", en = "Metadata (required)"),
  out_md_missing   = c(ja = "未入力：%s（「3. メタデータ」）", en = "Missing: %s (\"3. Metadata\")"),
  out_md_none      = c(ja = "「3. メタデータ」を開いて入力してください", en = "Open \"3. Metadata\" and fill it in"),
  out_contrib      = c(ja = "作成者・関係者の名前と所属（ローマ字）", en = "Contributor names and organizations (Latin letters)"),
  out_contrib_bad  = c(ja = "日本語や全角の文字があります（「3. メタデータ」）", en = "Japanese or full-width characters (\"3. Metadata\")"),
  out_taxa         = c(ja = "学名の照合", en = "Taxon matching"),
  out_taxa_none    = c(ja = "「4. 学名の照合」で照合してください", en = "Match the names in \"4. Match taxa\""),
  out_taxa_some    = c(ja = "GBIF で一致しない名前が %d 件あります（taxonID なしで保存されます）",
                       en = "%d name(s) not matched in GBIF (saved without taxonID)"),
  out_taxa_pending = c(ja = "まだ照合していない（または学名が未入力の）名前が %d 件あります（「4. 学名の照合」）",
                       en = "%d name(s) not matched yet or without a scientific name (\"4. Match taxa\")"),
  out_ok           = c(ja = "問題なし", en = "OK"),
  out_taxa_ok      = c(ja = "%d 分類群すべて一致", en = "All %d taxa matched"),
  out_engine       = c(ja = "表どうしの関係・メタデータの検証", en = "Relations between tables and metadata"),
  out_engine_res   = c(ja = "エラー %d 件、注意 %d 件", en = "%d error(s), %d warning(s)"),
  out_failed       = c(ja = "データパッケージを作れませんでした：%s", en = "The data package could not be built: %s"),
  out_col_severity = c(ja = "種類", en = "Severity"),
  out_col_where    = c(ja = "場所", en = "Where"),
  out_col_message  = c(ja = "内容", en = "Message"),
  out_frictionless = c(ja = "ブラウザ版では、Python の Frictionless による検証はできません。公開の前には、R パッケージ R2camtrapdp の validate_frictionless() で最終確認することをおすすめします。",
                       en = "Frictionless (Python) validation is not available in the browser. Before publishing, a final check with validate_frictionless() of the R package R2camtrapdp is recommended."),
  out_sev_error    = c(ja = "エラー", en = "Error"),
  out_sev_warning  = c(ja = "注意", en = "Warning"),
  out_utf8         = c(ja = "保存した CSV の文字コードは UTF-8 です。Excel でダブルクリックして開くと、日本語が文字化けすることがあります（データは正しく保存されています）。Excel で確認するときは、「データ」→「テキストまたは CSV から」で、文字コードに「65001: Unicode (UTF-8)」を選んで読み込んでください。",
                       en = "The CSV files are saved in UTF-8. Opening them in Excel by double-clicking may show Japanese text garbled (the data themselves are fine). To view them in Excel, use Data > From Text/CSV and choose \"65001: Unicode (UTF-8)\" as the file origin.")
))

# An R package installed on first use in the browser (see xl_fun()).
pkg_fun <- function(pkg, name) {
  if (!length(find.package(pkg, quiet = TRUE))) {
    if (is_webr()) getExportedValue("webr", "install")(pkg)
    else stop(sprintf("The R package %s is needed.", pkg))
  }
  getExportedValue(pkg, name)
}

# The data package as an R6_CamtrapDP object.
build_package <- function(key, tables, name_map, meta, cov, taxonomic, prof_json, tz) {
  fl <- get_flavor(key)
  E <- function(n) getExportedValue(ENGINE, n)
  dp <- E("R6_CamtrapDP")$new(tz = tz)
  dp$set_properties(version = fl$version, profile = profile_url(fl))
  obs <- tables$obs
  if (!is.null(name_map) && "scientificName" %in% names(obs)) {
    obs$scientificName <- name_map$scientificName[match(as.character(obs$scientificName),
                                                        name_map$original)]
  }
  data <- list(dep = tables$dep, media = tables$media, obs = obs)
  setter <- c(dep = "set_deployments", media = "set_media", obs = "set_observations")
  for (tb in names(setter)) {
    dp[[setter[[tb]]]](as.data.frame(data[[tb]]), schema = schema_url(fl, tb),
                       local_schema = schema_file(key, tb), validate = FALSE, tz = tz)
  }
  md <- meta
  md$spatial <- cov$spatial
  md$temporal <- cov$temporal
  md$taxonomic <- taxonomic
  dp$import_metadata(Filter(Negate(is.null), md))
  dp$profile_schema <- E("MetadataProfile")$new(version = fl$version, json = prof_json)
  dp
}

# Write the package and zip it.
write_package_zip <- function(dp, zipfile, tz) {
  dir <- file.path(tempdir(), paste0("ctdp-out-", format(Sys.time(), "%Y%m%d%H%M%OS3")))
  dp$update_created(tz = tz)
  suppressMessages(dp$out_camtrapdp(write = TRUE, directory = dir))
  files <- list.files(dir)
  pkg_fun("zip", "zip")(zipfile, files, root = dir)
  unlink(dir, recursive = TRUE)
  invisible(zipfile)
}

# ---- server ---------------------------------------------------------------------

# ctx: reactives of the other steps (metadata, coverage, status, contributor
# problems, taxonomic, name map, taxon counts, profile).
output_server <- function(input, output, session, built, t, lang, ctx) {
  result <- reactiveVal(NULL)

  # Everything the package is made of: the check is stale when this changes.
  snapshot <- reactive(list(input$ctdp_version, input$tz, built$dep, built$media, built$obs,
                            tryCatch(ctx$metadata(), error = function(e) NULL), ctx$coverage(),
                            ctx$taxonomic(), ctx$name_map()))

  # The app-side checks: data frame of item, state ("ok", "warning", "error"), note.
  checklist <- function() {
    rows <- list()
    add <- function(item, state, note) rows[[length(rows) + 1]] <<- list(item, state, note)
    for (tb in names(RESOURCES)) {
      d <- built[[tb]]
      add(sprintf(t("out_table"), RESOURCES[[tb]]), if (is.null(d)) "error" else "ok",
          if (is.null(d)) t("out_table_missing") else sprintf(t("out_table_ok"), nrow(d)))
    }
    meta <- tryCatch(ctx$metadata(), error = function(e) NULL)
    if (is.null(meta)) {
      add(t("out_metadata"), "error", t("out_md_none"))
    } else {
      st <- ctx$status()
      miss <- st$item[!st$ok & st$item != "taxonomic"]
      add(t("out_metadata"), if (length(miss)) "error" else "ok",
          if (length(miss)) sprintf(t("out_md_missing"), paste(vapply(miss, ctx$status_label, ""), collapse = "、"))
          else t("out_ok"))
    }
    bad <- nrow(ctx$contrib_problems()) > 0
    add(t("out_contrib"), if (bad) "error" else "ok", if (bad) t("out_contrib_bad") else t("out_ok"))
    k <- ctx$counts()
    ntax <- length(ctx$taxonomic())
    if (!ntax) {
      add(t("out_taxa"), "error", t("out_taxa_none"))
    } else {
      notes <- c(if (k[["other"]] > 0) sprintf(t("out_taxa_pending"), k[["other"]]),
                 if (k[["notfound"]] > 0) sprintf(t("out_taxa_some"), k[["notfound"]]))
      add(t("out_taxa"), if (length(notes)) "warning" else "ok",
          if (length(notes)) paste(notes, collapse = " / ") else sprintf(t("out_taxa_ok"), ntax))
    }
    data.frame(item = vapply(rows, `[[`, "", 1), state = vapply(rows, `[[`, "", 2),
               note = vapply(rows, `[[`, "", 3))
  }

  observeEvent(input$out_check, {
    cl <- checklist()
    res <- list(snapshot = snapshot(), checklist = cl, issues = NULL, error = NULL)
    if (!any(cl$state[1:3] == "error") && !is.null(tryCatch(ctx$metadata(), error = function(e) NULL))) {
      withProgress(message = t("out_checking"), value = 0.3, {
        out <- tryCatch({
          dp <- suppressWarnings(build_package(
            input$ctdp_version, list(dep = built$dep, media = built$media, obs = built$obs),
            ctx$name_map(), ctx$metadata(), ctx$coverage(), ctx$taxonomic(), ctx$profile(),
            input$tz %||% "Asia/Tokyo"))
          incProgress(0.4)
          list(issues = suppressWarnings(dp$validate(relations = TRUE, metadata = TRUE, summarize = FALSE)))
        }, error = function(e) list(error = conditionMessage(e)))
      })
      res$issues <- out$issues
      res$error <- out$error
    }
    result(res)
  })

  can_save <- reactive({
    r <- result()
    if (is.null(r) || !identical(r$snapshot, snapshot()) || !is.null(r$error)) return(FALSE)
    if (any(r$checklist$state == "error") || is.null(r$issues)) return(FALSE)
    !any(r$issues$severity == "error")
  })

  output$p_step5 <- renderUI({
    lang()
    tagList(
      p(class = "small text-muted", t("out_help")),
      div(class = "d-flex align-items-center gap-3 mb-3",
        actionButton("out_check", t("out_check"), class = "btn-primary", icon = icon("clipboard-check")),
        uiOutput("out_save_ui", inline = TRUE)),
      uiOutput("out_result"),
      p(class = "small text-muted mt-3", t("out_utf8")),
      p(class = "small text-muted", t("out_frictionless"))
    )
  })

  output$out_save_ui <- renderUI({
    # Shiny enables a download link once its handler is bound, so a disabled
    # state is shown with a plain button instead.
    if (can_save()) downloadButton("out_zip", t("out_save"), class = "btn-success")
    else tags$button(type = "button", class = "btn btn-success", disabled = NA,
                     icon("download"), t("out_save"))
  })

  output$out_result <- renderUI({
    r <- result()
    if (is.null(r)) return(div(class = "alert alert-secondary", t("out_not_checked")))
    stale <- !identical(r$snapshot, snapshot())
    eng <- r$issues
    n_err <- if (is.null(eng)) 0 else sum(eng$severity == "error")
    n_warn <- if (is.null(eng)) 0 else sum(eng$severity != "error")
    cl <- r$checklist
    if (!is.null(eng)) cl <- rbind(cl, data.frame(item = t("out_engine"),
      state = if (n_err) "error" else if (n_warn) "warning" else "ok",
      note = sprintf(t("out_engine_res"), n_err, n_warn)))
    badge <- function(s) span(class = paste("badge me-2", switch(s, ok = "bg-success",
      warning = "bg-warning text-dark", "bg-danger")),
      switch(s, ok = t("out_ok"), warning = t("out_sev_warning"), t("out_sev_error")))
    status <- if (stale) div(class = "alert alert-warning", t("out_stale"))
      else if (!is.null(r$error)) div(class = "alert alert-danger", sprintf(t("out_failed"), r$error))
      else if (can_save()) div(class = "alert alert-success", t("out_ready"))
      else div(class = "alert alert-danger", t("out_blocked"))
    tagList(
      status,
      layout_columns(col_widths = c(5, 7),
        card(card_header(t("out_checklist")),
          tags$ul(class = "list-unstyled mb-0 small",
            lapply(seq_len(nrow(cl)), function(i) tags$li(class = "mb-2",
              badge(cl$state[i]), strong(cl$item[i]), br(),
              span(class = "text-muted ms-1", cl$note[i]))))),
        card(card_header(t("out_issues")), issues_table(eng, t)))
    )
  })

  output$out_zip <- downloadHandler(
    filename = function() {
      nm <- tryCatch(ctx$metadata()$project$acronym, error = function(e) NULL) %||% "camtrapdp"
      paste0(gsub("[^A-Za-z0-9_-]", "_", nm), "_", format(Sys.Date(), "%Y%m%d"), ".zip")
    },
    content = function(file) {
      if (!isolate(can_save())) stop("The package has not been checked or has errors.")
      tz <- isolate(input$tz) %||% "Asia/Tokyo"
      dp <- suppressWarnings(build_package(
        isolate(input$ctdp_version),
        isolate(list(dep = built$dep, media = built$media, obs = built$obs)),
        isolate(ctx$name_map()), isolate(ctx$metadata()), isolate(ctx$coverage()),
        isolate(ctx$taxonomic()), isolate(ctx$profile()), tz))
      write_package_zip(dp, file, tz)
    },
    contentType = "application/zip"
  )
  list(can_save = can_save)
}

issues_table <- function(eng, t, max_rows = 200) {
  if (is.null(eng)) return(p(class = "text-muted small mb-0", "—"))
  if (!nrow(eng)) return(p(class = "text-success small mb-0", t("out_no_issues")))
  eng <- eng[order(eng$severity != "error"), , drop = FALSE]
  shown <- utils::head(eng, max_rows)
  where <- function(i) {
    paste(Filter(function(x) !is.na(x) && nzchar(x),
                 c(shown$source[i], shown$field[i],
                   if (!is.na(shown$row[i])) paste0("#", shown$row[i]))), collapse = " / ")
  }
  tagList(
    div(class = "ctdp-preview", style = "max-height: 420px; overflow-y: auto;",
      tags$table(class = "table table-sm small mb-0",
        tags$thead(tags$tr(tags$th(t("out_col_severity")), tags$th(t("out_col_where")),
                           tags$th(t("out_col_message")))),
        tags$tbody(lapply(seq_len(nrow(shown)), function(i) tags$tr(
          tags$td(span(class = paste("badge", if (shown$severity[i] == "error") "bg-danger" else "bg-warning text-dark"),
                       if (shown$severity[i] == "error") t("out_sev_error") else t("out_sev_warning"))),
          tags$td(tags$code(where(i))),
          tags$td(style = "white-space: normal;", shown$message[i])))))),
    if (nrow(eng) > max_rows) p(class = "small text-muted mt-1", sprintf(t("out_more_issues"), nrow(eng) - max_rows))
  )
}
