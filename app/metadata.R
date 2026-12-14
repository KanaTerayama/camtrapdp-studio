# Step 3: package metadata (datapackage.json).
#
# The form is driven by the Camtrap DP package profile of the chosen version:
# required properties and the allowed values (sampling design, capture method,
# contributor role, ...) are read from the profile, so that the bioacoustics
# profile (other capture methods, protocolType) works as the camera-trap one.
# Coverage that can be computed (created, spatial, temporal) is filled in from
# the data; taxonomic coverage comes from step 4. The metadata are kept as a
# plain list here and are put into the package in step 5.
#
# Japanese explanations are condensed from Table S1 of Terayama et al. (2026),
# https://doi.org/10.18960/hozen.2518 .

# ---- profile ------------------------------------------------------------------

PROFILE_CACHE <- new.env()
load_profile <- function(key) {
  if (is.null(PROFILE_CACHE[[key]])) {
    PROFILE_CACHE[[key]] <- fetch_json(profile_url(get_flavor(key)))
  }
  PROFILE_CACHE[[key]]
}

# The profile is "allOf: [data package, camtrap-dp part]"; merge the parts.
profile_part <- function(prof) {
  parts <- if (!is.null(prof$allOf)) prof$allOf else list(prof)
  out <- list(required = character(0), properties = list())
  for (p in parts) {
    out$required <- union(out$required, unlist(p$required))
    for (n in names(p$properties)) out$properties[[n]] <- p$properties[[n]]
  }
  out
}

# Allowed values at a path of properties, e.g. c("project", "samplingDesign").
profile_enum <- function(prof, path) {
  node <- list(properties = profile_part(prof)$properties)
  for (p in path) {
    if (!is.null(node$items)) node <- node$items
    node <- node$properties[[p]]
  }
  if (!is.null(node$items)) node <- node$items
  unlist(node$enum)
}

profile_required <- function(prof, path = NULL) {
  if (is.null(path)) return(profile_part(prof)$required)
  node <- profile_part(prof)$properties[[path]]
  if (!is.null(node$items)) node <- node$items
  unlist(node$required)
}

# ---- text ---------------------------------------------------------------------

I18N <- c(I18N, list(
  md_package       = c(ja = "データパッケージ", en = "Data package"),
  md_package_note  = c(ja = "タイトル・説明・キーワードは日本語でも入力できます。論文のデータとして公開する場合や、GBIF などで海外の利用者にも使ってもらいたい場合は、英語（または英語と日本語の併記）で書くと、見つけてもらいやすく、引用もされやすくなります。",
                       en = "Title, description and keywords may be written in Japanese. When publishing the data with a paper, or on GBIF for users abroad, writing them in English (or English and Japanese) makes the data easier to find and cite."),
  md_project       = c(ja = "調査プロジェクト", en = "Project"),
  md_contributors  = c(ja = "作成者・関係者", en = "Contributors"),
  md_licenses      = c(ja = "ライセンス", en = "Licenses"),
  md_help          = c(ja = "データパッケージ全体の情報（datapackage.json に書かれるメタデータ）を入力します。赤い「必須」の項目は必ず入力してください。項目名にカーソルを合わせると説明が表示されます。",
                       en = "Enter information about the whole data package (the metadata written to datapackage.json). Fields marked \"required\" must be filled in. Move the cursor over a field name to see what it means."),
  md_title         = c(ja = "タイトル", en = "Title"),
  md_description   = c(ja = "説明", en = "Description"),
  md_keywords      = c(ja = "キーワード（カンマ区切り）", en = "Keywords (comma-separated)"),
  md_homepage      = c(ja = "ホームページ", en = "Homepage"),
  md_citation      = c(ja = "推奨する引用", en = "Recommended citation"),
  md_coordprec     = c(ja = "座標の精度", en = "Coordinate precision"),
  md_proj_title    = c(ja = "プロジェクト名", en = "Project title"),
  md_proj_acronym  = c(ja = "略称", en = "Acronym"),
  md_proj_id       = c(ja = "プロジェクト ID", en = "Project ID"),
  md_proj_desc     = c(ja = "プロジェクトの説明", en = "Project description"),
  md_proj_path     = c(ja = "プロジェクトのウェブサイト", en = "Project website"),
  md_design        = c(ja = "サンプリング方法", en = "Sampling design"),
  md_capture       = c(ja = "撮影（記録）の方法", en = "Capture method"),
  md_indiv         = c(ja = "個体識別", en = "Individual animals"),
  md_indiv_yes     = c(ja = "個体識別した個体がいる", en = "Individuals were identified"),
  md_indiv_no      = c(ja = "個体識別していない", en = "No individuals identified"),
  md_level         = c(ja = "観察の単位", en = "Observation level"),
  md_protocol      = c(ja = "調査の種類", en = "Protocol type"),
  md_c_name        = c(ja = "名前（人・組織）", en = "Name (person or organization)"),
  md_c_email       = c(ja = "メール", en = "E-mail"),
  md_c_role        = c(ja = "役割", en = "Role"),
  md_c_org         = c(ja = "所属", en = "Organization"),
  md_c_path        = c(ja = "ウェブページ", en = "Web page"),
  md_c_add         = c(ja = "＋ 行を追加", en = "+ Add a row"),
  md_c_remove      = c(ja = "− 最後の行を削除", en = "- Remove the last row"),
  md_lic_data      = c(ja = "データ（CSV）のライセンス", en = "License of the data (CSV files)"),
  md_lic_media     = c(ja = "画像・動画・音声のライセンス", en = "License of the media files"),
  md_lic_none      = c(ja = "（指定しない）", en = "(not given)"),
  md_choose        = c(ja = "選択してください", en = "Please choose"),
  md_status        = c(ja = "入力の状況", en = "Status"),
  md_auto          = c(ja = "自動で設定される項目", en = "Set automatically"),
  md_created       = c(ja = "作成日時", en = "Created"),
  md_created_note  = c(ja = "保存したときの日時が入ります", en = "The date and time of saving"),
  md_spatial       = c(ja = "空間範囲", en = "Spatial coverage"),
  md_temporal      = c(ja = "期間", en = "Temporal coverage"),
  md_taxonomic     = c(ja = "分類群", en = "Taxonomic coverage"),
  md_from_dep      = c(ja = "「2. 列の対応付け」で deployments を変換すると設定されます",
                       en = "Set when deployments are converted in \"2. Map columns\""),
  md_from_step4    = c(ja = "「4. 学名の照合」で設定します", en = "Set in \"4. Match taxa\""),
  md_ok            = c(ja = "入力済み", en = "Done"),
  md_missing       = c(ja = "未入力", en = "Missing"),
  md_fix           = c(ja = "要修正", en = "Fix"),
  md_c_file        = c(ja = "CSV / Excel から一括入力", en = "Import from CSV / Excel"),
  md_c_file_note   = c(ja = "1 行に 1 人（1 組織）。列名は title（名前）, email（メール）, role（役割）, organization（所属）, path（ウェブページ）。日本語の列名でもかまいません。読み込むと下の表が置き換わります。",
                       en = "One person (or organization) per row. Columns: title, email, role, organization, path. Importing replaces the rows below."),
  md_c_template    = c(ja = "テンプレート（CSV）", en = "Template (CSV)"),
  md_c_imported    = c(ja = "%d 件を読み込みました（%s）。", en = "Imported %d row(s) (%s)."),
  md_c_no_title    = c(ja = "名前の列（title または 名前）が見つかりません。", en = "No name column (title) was found."),
  md_c_no_rows     = c(ja = "名前が入力された行がありません。", en = "No row has a name."),
  md_c_bad_role    = c(ja = "役割の値が認識できないため空欄にしました：%s", en = "Unknown role values were left empty: %s"),
  md_c_name_ph     = c(ja = "例：Taro Yamada", en = "e.g. Taro Yamada"),
  md_c_org_ph      = c(ja = "例：Example University", en = "e.g. Example University"),
  md_c_roman       = c(ja = "%d 行目の「%s」：日本語や全角の文字が含まれています。ローマ字（半角英字）で入力してください。",
                       en = "Row %d, \"%s\": contains Japanese or full-width characters. Please use Latin (romanized) letters."),
  md_preview       = c(ja = "datapackage.json のプレビュー（メタデータ部分）",
                       en = "Preview of datapackage.json (metadata part)")
))

# Labels of allowed values.
ENUM_LABELS <- list(
  samplingDesign = list(
    simpleRandom     = c(ja = "単純無作為（地点を無作為に配置）", en = "Simple random"),
    systematicRandom = c(ja = "系統的無作為（無作為だが規則的に配置）", en = "Systematic random"),
    clusteredRandom  = c(ja = "クラスター無作為（無作為だがまとまって配置）", en = "Clustered random"),
    experimental     = c(ja = "実験的（BACI デザインなど）", en = "Experimental"),
    targeted         = c(ja = "ターゲット型（けもの道・水場など、撮影されやすい場所を狙う）", en = "Targeted"),
    opportunistic    = c(ja = "機会的（事前の設計なく設置、少数のカメラでの調査など）", en = "Opportunistic")),
  captureMethod = list(
    activityDetection = c(ja = "動体検知", en = "Activity detection"),
    timeLapse         = c(ja = "タイムラプス", en = "Time lapse"),
    continuous        = c(ja = "連続録音", en = "Continuous"),
    recordingSchedule = c(ja = "録音スケジュール", en = "Recording schedule")),
  observationLevel = list(
    media = c(ja = "ファイルごと（media）", en = "Media"),
    event = c(ja = "イベントごと（event）", en = "Event")),
  role = list(
    contact               = c(ja = "連絡先（contact）", en = "Contact"),
    principalInvestigator = c(ja = "研究代表者（principalInvestigator）", en = "Principal investigator"),
    rightsHolder          = c(ja = "権利者（rightsHolder）", en = "Rights holder"),
    publisher             = c(ja = "公開者（publisher）", en = "Publisher"),
    contributor           = c(ja = "貢献者（contributor）", en = "Contributor")),
  protocolType = list(
    `camera-trapping` = c(ja = "カメラトラップ", en = "Camera trapping"),
    acoustic          = c(ja = "音響", en = "Acoustic"))
)

enum_choices <- function(values, what, lang) {
  labs <- vapply(values, function(v) {
    l <- ENUM_LABELS[[what]][[v]]
    if (is.null(l)) v else l[[lang]]
  }, character(1))
  stats::setNames(values, labs)
}

LICENSES <- list(
  `CC0-1.0`      = list(path = "https://creativecommons.org/publicdomain/zero/1.0/",
                        title = "CC0 1.0 Universal Public Domain Dedication"),
  `CC-BY-4.0`    = list(path = "https://creativecommons.org/licenses/by/4.0/",
                        title = "Creative Commons Attribution 4.0 International"),
  `CC-BY-NC-4.0` = list(path = "https://creativecommons.org/licenses/by-nc/4.0/",
                        title = "Creative Commons Attribution-NonCommercial 4.0 International")
)

META_HELP <- list(
  title = c(ja = "データパッケージの内容を表す短い一文。",
            en = "A one-sentence title of the data package."),
  description = c(ja = "データパッケージの説明。調査プロジェクトの説明とは別に書きます（Markdown も使えます）。",
                  en = "Description of the data package (not of the project). Markdown can be used."),
  keywords = c(ja = "データパッケージを検索するときに使われるキーワード。",
               en = "Keywords used to find the data package."),
  homepage = c(ja = "データパッケージに関連するホームページの URL。",
               en = "URL of a web page about the data package."),
  bibliographicCitation = c(ja = "このデータパッケージを引用するときの書き方。",
                            en = "How to cite the data package."),
  coordinatePrecision = c(ja = "deployments の緯度・経度の最も粗い精度（例：0.01）。希少種の地点の座標を丸めた場合に記載します。",
                          en = "Least precise coordinate precision of the deployments (e.g. 0.01), when coordinates were rounded (e.g. for rare species)."),
  project_title = c(ja = "調査プロジェクトの名前。データパッケージのタイトルとは別のものです。",
                    en = "Name of the project (not the title of the data package)."),
  project_acronym = c(ja = "プロジェクトの略称。", en = "Acronym of the project."),
  project_id = c(ja = "プロジェクトの ID。", en = "Identifier of the project."),
  project_description = c(ja = "調査プロジェクトの説明。データパッケージの説明とは別に書きます。",
                          en = "Description of the project (not of the data package)."),
  project_path = c(ja = "プロジェクトのウェブサイトの URL。", en = "URL of the project website."),
  samplingDesign = c(ja = "カメラの設置場所の選び方（Wearn & Glover-Kapfer 2017 による分類）。けもの道や水場など、動物が通りやすい場所を狙って設置した場合は、誘引餌を使っていなくても「ターゲット型（targeted）」を選びます。誘引餌を使ったかどうかは、ここではなく設置情報（deployments）の「誘引餌の使用（baitUse）」に記録します。",
                     en = "How the deployment locations were chosen (after Wearn & Glover-Kapfer 2017). Cameras aimed at features such as game trails or water holes are \"targeted\", with or without bait. Whether bait was used is recorded in the deployments (baitUse), not here."),
  captureMethod = c(ja = "画像・動画・音声を記録した方法。複数選べます。",
                    en = "How the media were captured. Several can be chosen."),
  individualAnimals = c(ja = "プロジェクト内に個体識別した個体がいるかどうか。",
                        en = "Whether individuals were identified in the project."),
  observationLevel = c(ja = "観察を記録した単位。media：ファイルごと（例：動画1本ごとに種・性別などを記録）。event：イベントごと（例：60秒以内の同じ種の撮影をまとめて記録）。",
                       en = "Level at which observations were recorded: per media file, or per event (a sequence of media)."),
  protocolType = c(ja = "調査の種類（カメラトラップ、音響）。", en = "Type of the survey protocol."),
  contributors = c(ja = "データパッケージの作成に貢献した人または組織。1人以上が必要です。名前と所属はローマ字（半角英字）で入力してください。",
                   en = "People or organizations who contributed to the data package. At least one is needed. Enter names and organizations in Latin (romanized) letters."),
  licenses = c(ja = "データ（CSV ファイル）と、画像・動画・音声ファイルそれぞれのライセンス。",
               en = "Licenses of the data (CSV files) and of the media files.")
)

meta_label <- function(key, help_key, lang, required = FALSE) {
  lab <- tr(key, lang)
  help <- META_HELP[[help_key]]
  out <- if (is.null(help)) span(lab) else
    tooltip(span(class = "ctdp-field", lab, span(class = "ctdp-info ms-1", "ⓘ")),
            help[[lang]], placement = "right")
  tagList(out, if (required) span(class = "badge bg-danger ms-1", tr("required", lang)))
}

# ---- form -----------------------------------------------------------------------

# Value of an input kept across re-renders (language or version switch).
keep <- function(input, id, default = NULL) {
  v <- isolate(input[[id]])
  if (is.null(v)) default else v
}

contributor_row <- function(i, input, lang, roles) {
  id <- function(x) sprintf("md_c%d_%s", i, x)
  layout_columns(
    col_widths = c(3, 3, 2, 2, 2), class = "mb-1",
    textInput(id("title"), if (i == 1) meta_label("md_c_name", "contributors", lang, TRUE),
              keep(input, id("title"), ""), width = "100%", placeholder = tr("md_c_name_ph", lang)),
    textInput(id("email"), if (i == 1) tr("md_c_email", lang), keep(input, id("email"), ""),
              width = "100%"),
    selectInput(id("role"), if (i == 1) tr("md_c_role", lang),
                c(stats::setNames("", "—"), enum_choices(roles, "role", lang)),
                keep(input, id("role"), if (i == 1) "contact" else ""), width = "100%"),
    textInput(id("org"), if (i == 1) tr("md_c_org", lang), keep(input, id("org"), ""),
              width = "100%", placeholder = tr("md_c_org_ph", lang)),
    textInput(id("path"), if (i == 1) tr("md_c_path", lang), keep(input, id("path"), ""),
              width = "100%")
  )
}

metadata_form <- function(input, lang, prof, n_contrib) {
  req_proj <- profile_required(prof, "project")
  designs <- profile_enum(prof, c("project", "samplingDesign"))
  captures <- profile_enum(prof, c("project", "captureMethod"))
  levels <- profile_enum(prof, c("project", "observationLevel"))
  protocols <- profile_enum(prof, c("project", "protocolType"))
  roles <- profile_enum(prof, c("contributors", "role"))
  lic_choices <- c(stats::setNames("", tr("md_lic_none", lang)),
                   stats::setNames(names(LICENSES), names(LICENSES)))
  is_req <- function(x) x %in% req_proj

  tagList(
    card(
      card_header(tr("md_project", lang)),
      layout_columns(col_widths = c(8, 4),
        textInput("md_proj_title", meta_label("md_proj_title", "project_title", lang, is_req("title")),
                  keep(input, "md_proj_title", ""), width = "100%"),
        textInput("md_proj_acronym", meta_label("md_proj_acronym", "project_acronym", lang),
                  keep(input, "md_proj_acronym", ""), width = "100%")),
      textAreaInput("md_proj_desc", meta_label("md_proj_desc", "project_description", lang),
                    keep(input, "md_proj_desc", ""), width = "100%", rows = 3),
      layout_columns(col_widths = c(8, 4),
        textInput("md_proj_path", meta_label("md_proj_path", "project_path", lang),
                  keep(input, "md_proj_path", ""), width = "100%"),
        textInput("md_proj_id", meta_label("md_proj_id", "project_id", lang),
                  keep(input, "md_proj_id", ""), width = "100%")),
      layout_columns(col_widths = c(6, 6),
        selectInput("md_design", meta_label("md_design", "samplingDesign", lang, is_req("samplingDesign")),
                    c(stats::setNames("", tr("md_choose", lang)),
                      enum_choices(designs, "samplingDesign", lang)),
                    keep(input, "md_design", ""), width = "100%"),
        checkboxGroupInput("md_capture", meta_label("md_capture", "captureMethod", lang, is_req("captureMethod")),
                           enum_choices(captures, "captureMethod", lang),
                           intersect(keep(input, "md_capture", captures[1]), captures), inline = TRUE)),
      layout_columns(col_widths = c(6, 6),
        radioButtons("md_indiv", meta_label("md_indiv", "individualAnimals", lang, is_req("individualAnimals")),
                     stats::setNames(c("false", "true"), c(tr("md_indiv_no", lang), tr("md_indiv_yes", lang))),
                     keep(input, "md_indiv", "false"), inline = TRUE),
        checkboxGroupInput("md_level", meta_label("md_level", "observationLevel", lang, is_req("observationLevel")),
                           enum_choices(levels, "observationLevel", lang),
                           intersect(keep(input, "md_level", "media"), levels), inline = TRUE)),
      if (length(protocols))
        checkboxGroupInput("md_protocol", meta_label("md_protocol", "protocolType", lang),
                           enum_choices(protocols, "protocolType", lang),
                           intersect(keep(input, "md_protocol", "acoustic"), protocols), inline = TRUE)
    ),
    card(
      card_header(tr("md_contributors", lang)),
      lapply(seq_len(n_contrib), contributor_row, input = input, lang = lang, roles = roles),
      uiOutput("md_c_warn"),
      div(actionButton("md_c_add", tr("md_c_add", lang), class = "btn-sm btn-outline-secondary"),
          actionButton("md_c_remove", tr("md_c_remove", lang), class = "btn-sm btn-outline-secondary")),
      div(class = "border-top pt-2 mt-1",
        layout_columns(col_widths = c(8, 4),
          fileInput("md_c_file", tr("md_c_file", lang), accept = INPUT_ACCEPT, width = "100%"),
          div(class = "pt-4", downloadButton("md_c_template", tr("md_c_template", lang),
                                             class = "btn-sm btn-outline-secondary"))),
        p(class = "small text-muted mb-1", tr("md_c_file_note", lang)),
        uiOutput("md_c_import_msg"))
    ),
    card(
      card_header(tr("md_package", lang)),
      p(class = "small text-muted", tr("md_package_note", lang)),
      textInput("md_title", meta_label("md_title", "title", lang), keep(input, "md_title", ""),
                width = "100%"),
      textAreaInput("md_description", meta_label("md_description", "description", lang),
                    keep(input, "md_description", ""), width = "100%", rows = 3),
      layout_columns(col_widths = c(6, 6),
        textInput("md_keywords", meta_label("md_keywords", "keywords", lang),
                  keep(input, "md_keywords", ""), width = "100%"),
        textInput("md_homepage", meta_label("md_homepage", "homepage", lang),
                  keep(input, "md_homepage", ""), width = "100%")),
      layout_columns(col_widths = c(9, 3),
        textInput("md_citation", meta_label("md_citation", "bibliographicCitation", lang),
                  keep(input, "md_citation", ""), width = "100%"),
        numericInput("md_coordprec", meta_label("md_coordprec", "coordinatePrecision", lang),
                     { v <- keep(input, "md_coordprec", NULL); if (length(v) && !is.na(v)) v else "" },
                     min = 0, width = "100%"))
    ),
    card(
      card_header(meta_label("md_licenses", "licenses", lang)),
      layout_columns(col_widths = c(6, 6),
        selectInput("md_lic_data", tr("md_lic_data", lang), lic_choices,
                    keep(input, "md_lic_data", "CC-BY-4.0"), width = "100%"),
        selectInput("md_lic_media", tr("md_lic_media", lang), lic_choices,
                    keep(input, "md_lic_media", ""), width = "100%"))
    )
  )
}

# ---- collect --------------------------------------------------------------------

nz <- function(x) if (is.null(x) || length(x) == 0 || all(is.na(x)) || !nzchar(trimws(x[1]))) NULL else trimws(x)

# The metadata entered in the form, as datapackage.json properties.
collect_metadata <- function(input, n_contrib, prof) {
  m <- list()
  m$title <- nz(input$md_title)
  m$description <- nz(input$md_description)
  kw <- nz(input$md_keywords)
  if (!is.null(kw)) m$keywords <- as.list(Filter(nzchar, trimws(strsplit(kw, "[,，、;]")[[1]])))
  m$homepage <- nz(input$md_homepage)
  m$bibliographicCitation <- nz(input$md_citation)
  if (!is.null(input$md_coordprec) && !is.na(input$md_coordprec)) m$coordinatePrecision <- input$md_coordprec

  contrib <- list()
  for (i in seq_len(n_contrib)) {
    g <- function(x) nz(input[[sprintf("md_c%d_%s", i, x)]])
    if (is.null(g("title"))) next
    ct <- list(title = g("title"), email = g("email"), path = g("path"), role = g("role"),
               organization = g("org"))
    contrib[[length(contrib) + 1]] <- Filter(Negate(is.null), ct)
  }
  if (length(contrib)) m$contributors <- contrib

  pr <- list(id = nz(input$md_proj_id), title = nz(input$md_proj_title),
             acronym = nz(input$md_proj_acronym), description = nz(input$md_proj_desc),
             path = nz(input$md_proj_path), samplingDesign = nz(input$md_design))
  if (length(input$md_capture)) pr$captureMethod <- as.list(input$md_capture)
  if (!is.null(input$md_indiv)) pr$individualAnimals <- identical(input$md_indiv, "true")
  if (length(input$md_level)) pr$observationLevel <- as.list(input$md_level)
  if (length(input$md_protocol) && length(profile_enum(prof, c("project", "protocolType")))) {
    pr$protocolType <- as.list(input$md_protocol)
  }
  m$project <- Filter(Negate(is.null), pr)

  lic <- list()
  for (sc in c("data", "media")) {
    nm <- nz(input[[paste0("md_lic_", sc)]])
    if (!is.null(nm)) lic[[length(lic) + 1]] <- c(list(name = nm), LICENSES[[nm]], list(scope = sc))
  }
  if (length(lic)) m$licenses <- lic
  m
}

# Contributor names and organizations must be romanized: portals such as GBIF
# show them to an international audience. Japanese (kanji, kana, CJK punctuation),
# Hangul and full-width forms are rejected; accented Latin letters (e.g. ü) are fine.
# Code points are compared directly: a regex with \x{...} fails in webR, whose
# input strings are not always marked as UTF-8.
NON_ROMAN <- rbind(c(0x3000, 0x30FF),  # CJK punctuation (、。 full-width space), kana
                   c(0x3400, 0x9FFF),  # kanji
                   c(0xF900, 0xFAFF),  # compatibility kanji
                   c(0xAC00, 0xD7AF),  # Hangul
                   c(0xFF00, 0xFFEF))  # full-width letters, half-width kana
has_non_roman <- function(x) {
  if (is.null(x) || !length(x) || is.na(x[1]) || !nzchar(x[1])) return(FALSE)
  cp <- utf8ToInt(enc2utf8(x[1]))
  if (anyNA(cp)) return(TRUE)
  any(vapply(seq_len(nrow(NON_ROMAN)), function(k)
    any(cp >= NON_ROMAN[k, 1] & cp <= NON_ROMAN[k, 2]), logical(1)))
}

# Contributor fields that are not romanized: data frame of row and field
# ("title" or "org"). Step 5 must refuse to save while this has rows.
contributor_problems <- function(input, n_contrib) {
  rows <- integer(0); fields <- character(0)
  for (i in seq_len(n_contrib)) for (f in c("title", "org")) {
    if (has_non_roman(input[[sprintf("md_c%d_%s", i, f)]])) {
      rows <- c(rows, i); fields <- c(fields, f)
    }
  }
  data.frame(row = rows, field = fields)
}

# ---- contributors from a file --------------------------------------------------

CONTRIB_SHEETS <- c("contributors", "contributor", "作成者・関係者", "作成者", "関係者")
CONTRIB_COLS <- list(
  title = c("title", "name", "名前", "氏名", "名前（人・組織）"),
  email = c("email", "e-mail", "mail", "メール", "メールアドレス"),
  role  = c("role", "役割"),
  org   = c("organization", "organisation", "affiliation", "所属"),
  path  = c("path", "url", "website", "webpage", "ウェブページ", "ウェブサイト")
)

CONTRIB_TEMPLATE <- data.frame(title = c("Taro Yamada", "Example Lab"),
                               email = c("taro.yamada@example.org", ""),
                               role = c("contact", "rightsHolder"),
                               organization = c("Example University", ""),
                               path = c("", "https://example.org"))

# Contributors in an imported table: list(rows = data frame with the columns of
# CONTRIB_COLS, bad_roles), or list(error = key of the message).
parse_contributors <- function(df, roles) {
  nm <- tolower(trimws(names(df)))
  col <- function(k) {
    j <- which(nm %in% tolower(CONTRIB_COLS[[k]]))
    if (!length(j)) return(rep("", nrow(df)))
    v <- as.character(df[[j[1]]]); v[is.na(v)] <- ""; trimws(v)
  }
  if (!any(nm %in% tolower(CONTRIB_COLS$title))) return(list(error = "md_c_no_title"))
  rows <- as.data.frame(lapply(stats::setNames(names(CONTRIB_COLS), names(CONTRIB_COLS)), col),
                        stringsAsFactors = FALSE)
  rows <- rows[nzchar(rows$title), , drop = FALSE]
  if (!nrow(rows)) return(list(error = "md_c_no_rows"))
  # Roles may be given as values (contact) or as the labels shown in the form.
  role_of <- function(v) {
    if (!nzchar(v)) return("")
    hit <- roles[tolower(roles) == tolower(v)]
    if (length(hit)) return(hit[1])
    for (r in roles) {
      l <- ENUM_LABELS$role[[r]]
      if (!is.null(l) && any(v == l | startsWith(l, v))) return(r)
    }
    NA_character_
  }
  rr <- vapply(rows$role, role_of, "")
  bad <- unique(rows$role[is.na(rr)])
  rr[is.na(rr)] <- ""
  rows$role <- unname(rr)
  rownames(rows) <- NULL
  list(rows = rows, bad_roles = bad)
}

# Coverage computed from the converted deployments.
coverage_from_deployments <- function(dep) {
  if (is.null(dep) || !nrow(dep)) return(NULL)
  lat <- suppressWarnings(as.numeric(dep$latitude))
  lon <- suppressWarnings(as.numeric(dep$longitude))
  out <- list()
  if (any(!is.na(lat)) && any(!is.na(lon))) {
    la <- range(lat, na.rm = TRUE); lo <- range(lon, na.rm = TRUE)
    out$spatial <- list(type = "Polygon", bbox = c(lo[1], la[1], lo[2], la[2]),
                        coordinates = list(list(c(lo[1], la[1]), c(lo[2], la[1]), c(lo[2], la[2]),
                                                c(lo[1], la[2]), c(lo[1], la[1]))))
  }
  st <- substr(as.character(dep$deploymentStart), 1, 10)
  en <- substr(as.character(dep$deploymentEnd), 1, 10)
  st <- st[!is.na(st) & nzchar(st)]; en <- en[!is.na(en) & nzchar(en)]
  if (length(st) && length(en)) out$temporal <- list(start = min(st), end = max(en))
  out
}

# Which required properties are filled: data frame of item, ok, fix (filled in
# but must be corrected, e.g. contributor names not romanized).
metadata_status <- function(m, cov, prof, has_taxonomic = FALSE, n_problems = 0) {
  req_proj <- profile_required(prof, "project")
  rows <- list(
    list("contributors", length(m$contributors) > 0 && n_problems == 0)
  )
  for (s in req_proj) rows[[length(rows) + 1]] <- list(paste0("project.", s), !is.null(m$project[[s]]))
  rows[[length(rows) + 1]] <- list("spatial", !is.null(cov$spatial))
  rows[[length(rows) + 1]] <- list("temporal", !is.null(cov$temporal))
  rows[[length(rows) + 1]] <- list("taxonomic", has_taxonomic)
  out <- data.frame(item = vapply(rows, `[[`, "", 1), ok = vapply(rows, `[[`, TRUE, 2))
  out$fix <- out$item == "contributors" & n_problems > 0
  out
}
