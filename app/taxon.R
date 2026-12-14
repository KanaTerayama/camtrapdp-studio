# Step 4: match the scientific names of the observations against the GBIF
# Backbone Taxonomy (species-match API, no registration needed).
#
# The matching rules are those of R2camtrapdp's set_taxon(method = "gbif_api")
# (branch feature/webr-support): only EXACT matches of the canonical name are
# kept, ACCEPTED > DOUBTFUL > SYNONYM (then the highest confidence), a synonym
# keeps its own usageKey, " sp." is dropped for the lookup, and the taxonID is
# http://www.gbif.org/species/<key>. For a synonym, the app also looks up the
# name GBIF uses instead and offers to change the name to it. The engine
# served to the browser (CRAN 2.1.0 on r-universe) does not have these rules
# yet, so the app does the lookup itself; once the engine is published, this
# can call the engine instead.
#
# Only the names are sent to GBIF, one request per distinct name, with a short
# pause between requests; results are cached for the session.

I18N <- c(I18N, list(
  tx_help          = c(ja = "「2. 列の対応付け」で変換した observations の学名（scientificName）を、GBIF の分類体系（GBIF Backbone Taxonomy）と照合します。GBIF に送るのは学名だけです。和名など学名でない値は、「照合する学名」に学名を入力してください。元の値は和名として残せます。",
                       en = "Matches the scientific names (scientificName) of the observations converted in \"2. Map columns\" against the GBIF Backbone Taxonomy. Only the names are sent to GBIF. For values that are not scientific names (e.g. common names), enter the scientific name under \"Name to match\"."),
  tx_need_obs      = c(ja = "先に「2. 列の対応付け」で observations を変換してください（scientificName に学名の列を対応付けます）。",
                       en = "First convert the observations in \"2. Map columns\" (map a column to scientificName)."),
  tx_no_names      = c(ja = "observations の scientificName に値がありません。",
                       en = "The observations have no values in scientificName."),
  tx_match         = c(ja = "GBIF で照合する", en = "Match with GBIF"),
  tx_matching      = c(ja = "GBIF と照合しています", en = "Matching with GBIF"),
  tx_col_original  = c(ja = "データの値", en = "Value in the data"),
  tx_col_n         = c(ja = "件数", en = "Rows"),
  tx_col_query     = c(ja = "照合する学名", en = "Name to match"),
  tx_col_jpn       = c(ja = "和名（任意）", en = "Japanese name (optional)"),
  tx_col_result    = c(ja = "結果", en = "Result"),
  tx_pending       = c(ja = "未照合", en = "Not matched yet"),
  tx_ok            = c(ja = "一致", en = "Matched"),
  tx_synonym       = c(ja = "シノニム：GBIF では、この学名の代わりに「%s」が採用されています。GBIF の分類情報と学名をそろえるには、データの学名を GBIF の学名に合わせる必要があります。データペーパーなどとして公開する場合は、元のデータから学名が変わることに注意してください。",
                       en = "Synonym: GBIF uses \"%s\" instead of this name. To keep the name consistent with the GBIF taxonomy, the name in your data needs to be changed to the GBIF name. When publishing (e.g. as a data paper), note that the name then differs from your original data."),
  tx_synonym_nn    = c(ja = "シノニム：GBIF では、この学名の代わりに別の学名が採用されています。GBIF のページで確認してください。",
                       en = "Synonym: GBIF uses another name instead of this one. Please check the GBIF page."),
  tx_use_accepted  = c(ja = "「%s」に合わせる", en = "Change to \"%s\""),
  tx_kept_synonym  = c(ja = "合わせない場合は、入力した学名のまま、GBIF に登録されているシノニムの学名 ID と紐づけられます。", en = "If you keep it, your name is linked to the GBIF ID of the synonym as registered in GBIF."),
  tx_doubtful      = c(ja = "GBIF で疑わしい名前（DOUBTFUL）とされています", en = "Marked as DOUBTFUL in GBIF"),
  tx_notfound      = c(ja = "見つかりません", en = "Not found"),
  tx_error         = c(ja = "通信エラー（もう一度照合してください）", en = "Request failed (match again)"),
  tx_enter         = c(ja = "学名を入力してください", en = "Enter a scientific name"),
  tx_roman         = c(ja = "学名はローマ字（半角英字）で入力してください", en = "Use Latin letters for the scientific name"),
  tx_use           = c(ja = "「%s」を使う", en = "Use \"%s\""),
  tx_did_you_mean  = c(ja = "もしかして：", en = "Did you mean: "),
  tx_summary       = c(ja = "%d 件の名前：一致 %d、見つからない %d、未照合・未入力 %d",
                       en = "%d names: %d matched, %d not found, %d not matched or empty"),
  tx_source        = c(ja = "照合先：GBIF Backbone Taxonomy（GBIF Secretariat）。結果のリンクから GBIF の該当ページを開けます。",
                       en = "Source: GBIF Backbone Taxonomy (GBIF Secretariat). The links open the taxon pages on GBIF."),
  tx_count         = c(ja = "%d 分類群（GBIF で一致 %d）", en = "%d taxa (%d matched in GBIF)"),
  tx_warn_epithet  = c(ja = "scientificName の多くが小文字で始まる1語です（例：%s）。種小名だけが入っているようです。",
                       en = "Most values of scientificName are one word in lower case (e.g. %s): they look like species epithets only."),
  tx_warn_genus    = c(ja = "scientificName の多くが1語です（例：%s）。データには種小名らしい列（%s）があり、属名だけが入っているようです。",
                       en = "Most values of scientificName are one word (e.g. %s), and the data have a column that looks like the species epithet (%s): they look like genus names only."),
  tx_warn_many     = c(ja = "scientificName に複数の分類名が並んでいるようです（例：%s）。学名は、同定できたいちばん下の階級の名前を1つだけにしてください（例：「Vulpes vulpes」、科までなら「Mustelidae」）。上位の分類は GBIF から自動で入ります。",
                       en = "scientificName seems to hold several taxon names (e.g. %s). Use one name only, the lowest taxon identified (e.g. Vulpes vulpes, or Mustelidae); the higher taxa come from GBIF."),
  tx_warn_fix      = c(ja = "属と種小名が別の列にある場合は、「2. 列の対応付け」の observations で、scientificName に属の列と種小名の列を（属 → 種小名の順に）両方選び、変換し直してください。科までしか分からない行もある場合は、科 → 属 → 種小名の順に選ぶと、行ごとに分かっているいちばん下の階級の名前が使われます。",
                       en = "If the genus and the species epithet are in separate columns, select both columns for scientificName (genus first) in \"2. Map columns\" (observations) and convert again. If some rows are identified only to family, select family, genus and species in this order: each row then gets the lowest rank filled in.")
))

GBIF_MATCH_URL <- "https://api.gbif.org/v1/species/match?verbose=true&name="
GBIF_URI <- "http://www.gbif.org/species/"
GBIF_USAGE_URL <- "https://api.gbif.org/v1/species/"
GBIF_PAUSE <- 0.2
GBIF_CACHE <- new.env(parent = emptyenv())
TAXON_FIELDS <- c("kingdom", "phylum", "class", "order", "family", "genus")

# A value of scientificName as built in step 2, tidied: genus and species joined
# from empty cells give "NA" parts or stray spaces.
tidy_sciname <- function(x) {
  x <- as.character(x)
  x[is.na(x)] <- ""
  x <- gsub("(^|\\s)NA(?=\\s|$)", " ", x, perl = TRUE)
  trimws(gsub("\\s+", " ", x))
}

# The name sent to GBIF: " sp." (genus only) is dropped, as in set_taxon().
lookup_name <- function(x) sub(" sp\\.?$", "", x)

# One GBIF lookup: list(ok, matched, taxonID, taxonRank, status, kingdom, ...,
# suggestion). ok = FALSE when the request failed (not cached, so it is retried).
gbif_match <- function(name) {
  key <- tolower(name)
  hit <- GBIF_CACHE[[key]]
  if (!is.null(hit)) return(hit)
  js <- tryCatch(fetch_json(paste0(GBIF_MATCH_URL, utils::URLencode(name, reserved = TRUE))),
                 error = function(e) NULL)
  if (is.null(js)) return(list(ok = FALSE))
  cands <- c(list(js), js$alternatives %||% list())
  # A genus name comes back as matchType HIGHERRANK, while EXACT alternatives
  # may be placeholder records of rank SPECIES (e.g. "Corvus spec" for Corvus),
  # so HIGHERRANK counts when the name itself is the same, and a rank that fits
  # the number of words in the name is preferred.
  exact <- Filter(function(x) {
    (x$matchType %||% "") %in% c("EXACT", "HIGHERRANK") && !is.null(x$usageKey) &&
      identical(tolower(x$canonicalName %||% ""), key)
  }, cands)
  hit <- list(ok = TRUE, matched = length(exact) > 0)
  if (!hit$matched) {
    # The likely intended name: the best FUZZY candidate. For a misspelt
    # species GBIF often answers with the genus (HIGHERRANK) and lists the
    # species only among the alternatives.
    fuzzy <- Filter(function(x) identical(x$matchType, "FUZZY") && !is.null(x$canonicalName) &&
                      as.numeric(x$confidence %||% 0) >= 80, cands)
    if (length(fuzzy)) {
      conf <- vapply(fuzzy, function(x) as.numeric(x$confidence %||% 0), 1)
      hit$suggestion <- fuzzy[[which.max(conf)]]$canonicalName
    }
  } else {
    words <- length(strsplit(key, " ", fixed = TRUE)[[1]])
    infra <- c("SPECIES", "SUBSPECIES", "VARIETY", "FORM")
    fits <- vapply(exact, function(x) {
      r <- x$rank %||% ""
      if (words == 1) !(r %in% infra) else if (words == 2) r == "SPECIES" else r %in% infra[-1]
    }, TRUE)
    # Camera traps and sound recorders record animals: for a name shared by an
    # animal and a plant genus (e.g. Morus, gannets / mulberries), prefer Animalia.
    animal <- vapply(exact, function(x) identical(x$kingdom, "Animalia"), TRUE)
    rank <- vapply(exact, function(x) switch(x$status %||% "", ACCEPTED = 1, DOUBTFUL = 2, 3), 1)
    conf <- vapply(exact, function(x) as.numeric(x$confidence %||% 0), 1)
    best <- exact[[order(!fits, !animal, rank, -conf)[1]]]
    hit$taxonID <- paste0(GBIF_URI, best$usageKey)
    hit$taxonRank <- tolower(best$rank %||% "")
    hit$status <- best$status %||% ""
    for (f in TAXON_FIELDS) hit[[f]] <- best[[f]]
    # For a synonym, the name GBIF uses instead (proposed to the user in step 4).
    if (identical(hit$status, "SYNONYM") && !is.null(best$acceptedUsageKey)) {
      acc <- tryCatch(fetch_json(paste0(GBIF_USAGE_URL, best$acceptedUsageKey))$canonicalName,
                      error = function(e) NULL)
      hit$accepted <- acc %||% best[[tolower(best$rank %||% "")]]
    }
  }
  assign(key, hit, envir = GBIF_CACHE)
  hit
}

# Distinct values of scientificName in the converted observations.
taxon_rows <- function(obs) {
  if (is.null(obs) || !"scientificName" %in% names(obs)) return(NULL)
  v <- as.character(obs$scientificName)
  v <- v[!is.na(v) & nzchar(trimws(v))]
  if (!length(v)) return(data.frame(original = character(0), n = integer(0), tidy = character(0)))
  tab <- table(v)
  out <- data.frame(original = names(tab), n = as.integer(tab), stringsAsFactors = FALSE)
  out$tidy <- tidy_sciname(out$original)
  out[nzchar(out$tidy), , drop = FALSE]
}

# Genus and species epithet in separate columns, but only one of them mapped to
# scientificName: most names are then one word. Returns the message (key and
# arguments) or NULL.
SPECIES_COLS <- "^(species|specificepithet|specific_epithet|epithet|種小名|種名)$"
name_split_warning <- function(tidy, raw_cols, selected) {
  if (!length(tidy)) return(NULL)
  one <- !grepl(" ", tidy, fixed = TRUE)
  lower <- one & grepl("^[a-z]", tidy)
  upper <- one & grepl("^[A-Z]", tidy)
  ex <- function(v) paste(utils::head(v, 3), collapse = ", ")
  many <- lengths(strsplit(tidy, " ", fixed = TRUE)) >= 4
  if (mean(many) >= 0.5) return(list(key = "tx_warn_many", args = list(ex(tidy[many]))))
  if (mean(lower) >= 0.5) return(list(key = "tx_warn_epithet", args = list(ex(tidy[lower]))))
  sp <- setdiff(grep(SPECIES_COLS, raw_cols, ignore.case = TRUE, value = TRUE), selected)
  if (mean(upper) >= 0.5 && length(sp)) {
    return(list(key = "tx_warn_genus", args = list(ex(tidy[upper]), sp[1])))
  }
  NULL
}

# Default of "Name to match" and "Japanese name": a value in Japanese is taken
# as a Japanese name, and the scientific name must be entered.
taxon_defaults <- function(tidy) {
  jp <- vapply(tidy, has_non_roman, TRUE)
  list(query = ifelse(jp, "", tidy), jpn = ifelse(jp, tidy, ""))
}

taxon_state <- function(query, res) {
  if (!nzchar(query)) return("enter")
  if (has_non_roman(query)) return("roman")
  if (is.null(res)) return("pending")
  if (!isTRUE(res$ok)) return("error")
  if (isTRUE(res$matched)) "ok" else "notfound"
}

# The taxonomic block of datapackage.json. Several values that resolve to the
# same scientific name give one taxon.
build_taxonomic <- function(queries, jpn, results, ranks) {
  out <- list()
  for (i in seq_along(queries)) {
    q <- queries[i]
    if (!nzchar(q) || has_non_roman(q) || q %in% names(out)) next
    r <- results[[lookup_name(q)]]
    tx <- list(scientificName = q)
    if (isTRUE(r$matched)) {
      tx$taxonID <- r$taxonID
      if (r$taxonRank %in% ranks) tx$taxonRank <- r$taxonRank
      for (f in TAXON_FIELDS) if (!is.null(r[[f]])) tx[[f]] <- r[[f]]
    }
    if (nzchar(jpn[i])) tx$vernacularNames <- list(jpn = jpn[i])
    out[[q]] <- tx
  }
  unname(out)
}

# ---- server ---------------------------------------------------------------------

# Returns a list of reactives: taxonomic (list for datapackage.json), name_map
# (data frame original -> scientificName to write in the observations, NA for
# none) and status (counts).
taxon_server <- function(input, output, session, built, t, lang, profile, data) {
  results <- reactiveVal(list())
  gen <- reactiveVal(0)
  rows <- reactive({
    r <- taxon_rows(built$obs)
    isolate(gen(gen() + 1))
    r
  })
  id <- function(i, x) sprintf("tx%d_%d_%s", isolate(gen()), i, x)

  current <- reactive({
    r <- rows()
    if (is.null(r) || !nrow(r)) return(NULL)
    d <- taxon_defaults(r$tidy)
    val <- function(i, x, def) { v <- input[[id(i, x)]]; if (is.null(v)) def else trimws(v) }
    r$query <- vapply(seq_len(nrow(r)), function(i) val(i, "q", d$query[i]), "")
    r$jpn <- vapply(seq_len(nrow(r)), function(i) val(i, "jpn", d$jpn[i]), "")
    res <- results()
    r$state <- vapply(seq_len(nrow(r)), function(i)
      taxon_state(r$query[i], res[[lookup_name(r$query[i])]]), "")
    r
  })

  observeEvent(input$tx_match, {
    r <- current()
    req(r)
    todo <- unique(lookup_name(r$query[r$state %in% c("pending", "error", "ok", "notfound")]))
    res <- results()
    todo <- todo[vapply(todo, function(n) !isTRUE(res[[n]]$ok), TRUE)]
    if (!length(todo)) return()
    withProgress(message = t("tx_matching"), value = 0, {
      for (k in seq_along(todo)) {
        if (k > 1 && is.null(GBIF_CACHE[[tolower(todo[k])]])) Sys.sleep(GBIF_PAUSE)
        res[[todo[k]]] <- gbif_match(todo[k])
        incProgress(1 / length(todo), detail = todo[k])
      }
    })
    results(res)
  })

  observeEvent(input$tx_use, {
    u <- input$tx_use
    updateTextInput(session, id(as.integer(u$i), "q"), value = u$name)
  })

  output$p_step4 <- renderUI({
    lang()
    if (is.null(built$obs) || !"scientificName" %in% names(built$obs)) {
      return(div(class = "alert alert-secondary", t("tx_need_obs")))
    }
    r <- rows()
    if (!nrow(r)) return(div(class = "alert alert-secondary", t("tx_no_names")))
    d <- taxon_defaults(r$tidy)
    warn <- name_split_warning(r$tidy, names(data$obs),
                               isolate(input[[map_id("obs", "scientificName", "cols")]]))
    tagList(
      p(class = "small text-muted", t("tx_help")),
      if (!is.null(warn)) div(class = "alert alert-warning",
        do.call(sprintf, c(list(t(warn$key)), warn$args)),
        if (warn$key != "tx_warn_many") tagList(br(), t("tx_warn_fix"))),
      div(class = "d-flex align-items-center gap-3 mb-2",
        actionButton("tx_match", t("tx_match"), class = "btn-primary", icon = icon("magnifying-glass")),
        uiOutput("tx_summary", inline = TRUE),
        div(class = "ms-auto", uiOutput("next4_ui", inline = TRUE))),
      card(
        tags$table(class = "table table-sm align-middle mb-0 ctdp-taxa",
          tags$thead(tags$tr(tags$th(t("tx_col_original")), tags$th(class = "text-end", t("tx_col_n")),
                             tags$th(t("tx_col_query")), tags$th(t("tx_col_jpn")),
                             tags$th(t("tx_col_result")))),
          tags$tbody(lapply(seq_len(nrow(r)), function(i) tags$tr(
            tags$td(tags$code(r$original[i])),
            tags$td(class = "text-end", r$n[i]),
            tags$td(textInput(id(i, "q"), NULL, keep(input, id(i, "q"), d$query[i]), width = "100%")),
            tags$td(textInput(id(i, "jpn"), NULL, keep(input, id(i, "jpn"), d$jpn[i]), width = "100%")),
            tags$td(uiOutput(sprintf("tx_res_%d", i))))))
        )
      ),
      p(class = "small text-muted mt-2", t("tx_source"))
    )
  })

  # Result cells, re-drawn without re-drawing the inputs.
  observe({
    r <- rows()
    if (is.null(r)) return()
    lapply(seq_len(nrow(r)), function(i) {
      output[[sprintf("tx_res_%d", i)]] <- renderUI({
        cur <- current()
        req(cur, i <= nrow(cur))
        q <- cur$query[i]
        res <- results()[[lookup_name(q)]]
        badge <- function(cls, txt) span(class = paste("badge me-1", cls), txt)
        switch(cur$state[i],
          enter = span(class = "small text-muted", t("tx_enter")),
          roman = span(class = "small text-danger", t("tx_roman")),
          pending = badge("bg-secondary", t("tx_pending")),
          error = badge("bg-warning text-dark", t("tx_error")),
          notfound = tagList(badge("bg-danger", t("tx_notfound")),
            if (!is.null(res$suggestion)) span(class = "small",
              t("tx_did_you_mean"),
              tags$button(type = "button", class = "btn btn-link btn-sm p-0 align-baseline", style = "text-transform: none;",
                onclick = sprintf("Shiny.setInputValue('tx_use', {i: %d, name: %s}, {priority: 'event'})",
                                  i, jsonlite::toJSON(res$suggestion, auto_unbox = TRUE)),
                sprintf(t("tx_use"), res$suggestion)))),
          ok = tagList(badge("bg-success", t("tx_ok")),
            tags$a(class = "small", href = sub("^http:", "https:", res$taxonID), target = "_blank",
                   sub(GBIF_URI, "GBIF ", res$taxonID, fixed = TRUE)),
            span(class = "small text-muted ms-1",
                 paste(c(res$taxonRank, unlist(res[c("class", "order", "family")])), collapse = " · ")),
            if (identical(res$status, "DOUBTFUL")) div(class = "small text-warning-emphasis", t("tx_doubtful")),
            if (identical(res$status, "SYNONYM")) {
              acc <- res$accepted
              if (is.null(acc) || !nzchar(acc)) div(class = "small text-warning-emphasis", t("tx_synonym_nn"))
              else div(class = "small text-warning-emphasis mt-1",
                sprintf(t("tx_synonym"), acc), br(),
                tags$button(type = "button", class = "btn btn-outline-warning btn-sm py-0 mt-1", style = "text-transform: none;",
                  onclick = sprintf("Shiny.setInputValue('tx_use', {i: %d, name: %s}, {priority: 'event'})",
                                    i, jsonlite::toJSON(acc, auto_unbox = TRUE)),
                  sprintf(t("tx_use_accepted"), acc)),
                div(class = "text-muted mt-1", t("tx_kept_synonym")))
            }))
      })
    })
  })

  counts <- reactive({
    cur <- current()
    if (is.null(cur)) return(NULL)
    c(n = nrow(cur), ok = sum(cur$state == "ok"), notfound = sum(cur$state == "notfound"),
      other = sum(!cur$state %in% c("ok", "notfound")))
  })
  output$tx_summary <- renderUI({
    k <- counts()
    req(k)
    span(class = "small", sprintf(t("tx_summary"), k[["n"]], k[["ok"]], k[["notfound"]], k[["other"]]))
  })

  taxonomic <- reactive({
    cur <- current()
    if (is.null(cur)) return(list())
    ranks <- tryCatch(profile_enum(profile(), c("taxonomic", "taxonRank")), error = function(e) NULL)
    if (!length(ranks)) ranks <- c("kingdom", "phylum", "class", "order", "family", "genus",
                                   "species", "subspecies")
    build_taxonomic(cur$query, cur$jpn, results(), ranks)
  })
  name_map <- reactive({
    cur <- current()
    if (is.null(cur)) return(NULL)
    q <- ifelse(nzchar(cur$query) & !vapply(cur$query, has_non_roman, TRUE), cur$query, NA)
    data.frame(original = cur$original, scientificName = unname(q))
  })
  list(taxonomic = taxonomic, name_map = name_map, counts = counts)
}
