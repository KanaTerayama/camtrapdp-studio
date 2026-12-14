# Step 2: map the columns of the user's CSV files to the fields of the Camtrap DP
# table schemas. Schema-driven, as in R2camtrapdp: the fields, types, required
# flags and allowed values all come from the table schema of the chosen version
# (or variant), and the tables are built with the engine's ctdp_build_table().
# This file only adds labels and name guesses.


# Japanese / English labels for the common fields (others show the field name).
FIELD_LABELS <- list(
  deploymentID = c(ja = "設置ID", en = "Deployment ID"),
  latitude = c(ja = "緯度", en = "Latitude"),
  longitude = c(ja = "経度", en = "Longitude"),
  deploymentStart = c(ja = "設置開始の日時", en = "Start date and time"),
  deploymentStart_date = c(ja = "設置開始の日付", en = "Start date"),
  deploymentStart_time = c(ja = "設置開始の時刻", en = "Start time"),
  deploymentEnd = c(ja = "設置終了の日時", en = "End date and time"),
  deploymentEnd_date = c(ja = "設置終了の日付", en = "End date"),
  deploymentEnd_time = c(ja = "設置終了の時刻", en = "End time"),
  locationID = c(ja = "地点ID", en = "Location ID"),
  locationName = c(ja = "地点名", en = "Location name"),
  coordinateUncertainty = c(ja = "座標の誤差（m）", en = "Coordinate uncertainty (m)"),
  setupBy = c(ja = "設置者", en = "Set up by"),
  cameraID = c(ja = "カメラID", en = "Camera ID"),
  cameraModel = c(ja = "カメラの機種", en = "Camera model"),
  cameraDelay = c(ja = "撮影の間隔（秒）", en = "Camera delay (s)"),
  cameraHeight = c(ja = "設置の高さ（m）", en = "Camera height (m)"),
  baitUse = c(ja = "誘引餌の使用", en = "Bait used"),
  habitat = c(ja = "生息環境", en = "Habitat"),
  deploymentComments = c(ja = "備考", en = "Comments"),
  mediaID = c(ja = "メディアID", en = "Media ID"),
  timestamp = c(ja = "撮影の日時", en = "Timestamp"),
  timestamp_date = c(ja = "撮影の日付", en = "Date"),
  timestamp_time = c(ja = "撮影の時刻", en = "Time"),
  filePath = c(ja = "ファイルの場所（URL・パス）", en = "File path or URL"),
  filePublic = c(ja = "ファイルを公開するか（TRUE/FALSE）", en = "File is public (TRUE/FALSE)"),
  fileMediatype = c(ja = "ファイルの形式（例 image/jpeg）", en = "Media type (e.g. image/jpeg)"),
  fileName = c(ja = "ファイル名", en = "File name"),
  captureMethod = c(ja = "撮影の方法", en = "Capture method"),
  favorite = c(ja = "お気に入り", en = "Favorite"),
  mediaComments = c(ja = "備考", en = "Comments"),
  observationID = c(ja = "観察ID", en = "Observation ID"),
  eventID = c(ja = "イベントID", en = "Event ID"),
  eventStart = c(ja = "イベント開始の日時", en = "Event start"),
  eventStart_date = c(ja = "イベント開始の日付", en = "Event start date"),
  eventStart_time = c(ja = "イベント開始の時刻", en = "Event start time"),
  eventEnd = c(ja = "イベント終了の日時", en = "Event end"),
  eventEnd_date = c(ja = "イベント終了の日付", en = "Event end date"),
  eventEnd_time = c(ja = "イベント終了の時刻", en = "Event end time"),
  observationLevel = c(ja = "観察の単位（media / event）", en = "Observation level (media / event)"),
  observationType = c(ja = "観察の種類（animal, human, blank など）", en = "Observation type (animal, human, blank, ...)"),
  scientificName = c(ja = "学名", en = "Scientific name"),
  count = c(ja = "個体数", en = "Count"),
  lifeStage = c(ja = "齢区分", en = "Life stage"),
  sex = c(ja = "性別", en = "Sex"),
  behavior = c(ja = "行動", en = "Behavior"),
  individualID = c(ja = "個体ID", en = "Individual ID"),
  classificationMethod = c(ja = "同定の方法（human / machine）", en = "Classification method (human / machine)"),
  classifiedBy = c(ja = "同定者", en = "Classified by"),
  classificationProbability = c(ja = "同定の確からしさ（0〜1）", en = "Classification probability (0-1)"),
  observationComments = c(ja = "備考", en = "Comments"),
  elevation = c(ja = "標高（m）", en = "Elevation (m)"),
  deviceID = c(ja = "機器ID", en = "Device ID"),
  deviceModel = c(ja = "機器の機種", en = "Device model"),
  devicePlatform = c(ja = "機器の種類", en = "Device platform"),
  deviceDelay = c(ja = "録音の間隔（秒）", en = "Device delay (s)"),
  deviceHeight = c(ja = "設置の高さ（m）", en = "Device height (m)"),
  recordingSchedule = c(ja = "録音スケジュール", en = "Recording schedule"),
  locationType = c(ja = "地点の種類", en = "Location type"),
  duration = c(ja = "録音の長さ（秒）", en = "Duration (s)"),
  samplingFrequency = c(ja = "サンプリング周波数（Hz）", en = "Sampling frequency (Hz)"),
  bitDepth = c(ja = "ビット深度", en = "Bit depth"),
  gain = c(ja = "ゲイン（dB）", en = "Gain (dB)"),
  channels = c(ja = "チャンネル数", en = "Channels"),
  frequencyLow = c(ja = "周波数の下限（Hz）", en = "Lowest frequency (Hz)"),
  frequencyHigh = c(ja = "周波数の上限（Hz）", en = "Highest frequency (Hz)"),
  deviceSetupType = c(ja = "機器の設置作業の種類", en = "Device setup type")
)

# Other column names that usually mean a field (compared case-insensitively).
ALIASES <- list(
  latitude = c("lat", "緯度"), longitude = c("lon", "lng", "long", "経度"),

  cameraDelay = "Delay", cameraHeight = "Height", baitUse = "bait",

  observationID = c("obsID", "観察ID"), mediaID = c("medID", "メディアID"),
  fileName = c("filename", "ファイル名"), count = c("individualCount", "個体数"),
  scientificName = "学名"
)

field_label <- function(field, lang) {
  lab <- FIELD_LABELS[[field]]
  txt <- if (is.null(lab)) field else lab[[lang]]
  if (identical(txt, field)) field else sprintf("%s (%s)", txt, field)
}

# Date and time kept in two columns, for a date-time field: candidates for
# the date column and the time column.
DATETIME_PAIRS <- list(
  deploymentStart = list(c("startDate", "deploymentStart_date", "開始日"),
                         c("startTime", "deploymentStart_time", "開始時刻")),
  deploymentEnd = list(c("endDate", "deploymentEnd_date", "終了日"),
                       c("endTime", "deploymentEnd_time", "終了時刻")),
  timestamp = list(c("date", "timestamp_date", "撮影日"),
                   c("time", "timestamp_time", "撮影時刻"))
)

guess_column <- function(field, cols) {
  cand <- tolower(c(field, ALIASES[[field]]))
  hit <- cols[tolower(cols) %in% cand]
  if (length(hit)) return(hit[1])
  pair <- DATETIME_PAIRS[[field]]
  if (!is.null(pair)) {
    d <- cols[tolower(cols) %in% tolower(pair[[1]])]
    t <- cols[tolower(cols) %in% tolower(pair[[2]])]
    if (length(d) && length(t)) return(c(d[1], t[1]))
  }
  character(0)
}

# A constant typed by the user: TRUE/FALSE and numbers get their type.
parse_constant <- function(x) {
  x <- trimws(x)
  if (grepl("^(true|false)$", x, ignore.case = TRUE)) return(toupper(x) == "TRUE")
  if (grepl("^-?[0-9]+(\\.[0-9]+)?$", x)) return(as.numeric(x))
  x
}

# Separators the user can choose for joining columns. Characters that often
# break later reading are not offered: comma, semicolon, tab and space (CSV and
# other delimiters), "|" (Camtrap DP's list separator in tags), quotes, slashes,
# colons and non-ASCII characters.
JOIN_SEPS <- c("_" = "_", "-" = "-", "." = ".", none = "")

# Separator used when several columns are joined: the user's choice ("_" by
# default); always a space for the scientific name (genus + species) and for
# date-time fields (date + time), which are read that way.
join_sep <- function(field, sch = NULL, sep = "_") {
  if (field == "scientificName") return(" ")
  if (!is.null(sch) && field %in% sch$field_names() &&
      sch$field_type(field) %in% c("datetime", "date", "time")) return(" ")
  if (is.null(sep) || !sep %in% JOIN_SEPS) "_" else sep
}

# fileMediatype from the file extension (in fileName or filePath).
AUTO <- "__auto__"
MEDIATYPES <- c(jpg = "image/jpeg", jpeg = "image/jpeg", png = "image/png", gif = "image/gif",
                tif = "image/tiff", tiff = "image/tiff", bmp = "image/bmp", heic = "image/heic",
                mp4 = "video/mp4", m4v = "video/mp4", avi = "video/x-msvideo",
                mov = "video/quicktime", wmv = "video/x-ms-wmv", mts = "video/mp2t",
                wav = "audio/wav", mp3 = "audio/mpeg", flac = "audio/flac", m4a = "audio/mp4",
                ogg = "audio/ogg")
mediatype_from_name <- function(x) {
  ext <- tolower(tools::file_ext(sub("[?#].*$", "", as.character(x))))
  unname(MEDIATYPES[ext])
}

# Fields whose value differs from one record to the next (one media file, one
# observation): only a column can be used, never a constant.
NO_CONSTANT <- c("favorite", "lifeStage", "sex", "cameraSetupType", "deviceSetupType")

# Fields that may be filled from several scientific-name columns (as for
# scientificName: the lowest rank filled in per row).
TAXON_FIELDS_MULTI <- c("scientificName", "observationType")

# Constant choices offered for a field, or NULL for free text: the allowed
# values (enum), TRUE / FALSE, or common media types (with automatic detection).
constant_choices <- function(tbl, field, sch, lang) {
  if (is.null(sch) || !field %in% sch$field_names() || field %in% NO_CONSTANT) return(NULL)
  pick <- stats::setNames("", tr("constant_choose", lang))
  if (field == "fileMediatype") {
    return(c(pick, stats::setNames(AUTO, tr("mediatype_auto", lang)),
             stats::setNames(unique(MEDIATYPES), unique(MEDIATYPES))))
  }
  en <- unlist(sch$field(field)$constraints$enum)
  if (length(en)) return(c(pick, stats::setNames(as.character(en), as.character(en))))
  if (identical(sch$field_type(field), "boolean")) return(c(pick, "TRUE" = "TRUE", "FALSE" = "FALSE"))
  NULL
}

# scientificName from several rank columns chosen from higher to lower (e.g.
# family, genus, species): per row, the lowest rank that is filled in. An
# epithet (a word in lower case) is joined to the names before it, so that
# genus + species gives "Vulpes vulpes", genus + species + subspecies gives
# "Cervus nippon yesoensis", and a row identified only to family gives "Canidae".
lowest_taxon <- function(df) {
  m <- as.matrix(as.data.frame(lapply(df, function(x) {
    x <- trimws(as.character(x)); x[is.na(x) | x %in% c("NA", "")] <- NA; x
  })))
  apply(m, 1, function(v) {
    v <- v[!is.na(v)]
    if (!length(v)) return(NA_character_)
    k <- length(v)
    while (k > 1 && grepl("^[a-z]", v[k])) k <- k - 1
    paste(v[k:length(v)], collapse = " ")
  })
}

# Value of one field from the chosen columns (joined) or the constant.
field_value <- function(df, cols, const, field = "", sch = NULL, sep = "_") {
  cols <- intersect(cols %||% character(0), names(df))
  if (length(cols) == 1) return(df[[cols]])
  if (length(cols) > 1 && field %in% TAXON_FIELDS_MULTI) return(lowest_taxon(df[cols]))
  if (length(cols) > 1) {
    return(do.call(paste, c(unname(as.list(df[cols])), sep = join_sep(field, sch, sep))))
  }
  if (identical(const, AUTO)) return(NULL)  # filled in by mapping_args()
  if (!is.null(const) && nzchar(trimws(const))) return(parse_constant(const))
  NULL
}

map_id <- function(tbl, field, what) sprintf("map_%s_%s_%s", tbl, field, what)

# One row of the mapping form.
mapping_row <- function(tbl, field, required, cols, lang, input, sch = NULL) {
  id_cols <- map_id(tbl, field, "cols")
  id_const <- map_id(tbl, field, "const")
  sel <- isolate(input[[id_cols]])
  if (is.null(sel)) sel <- guess_column(field, cols)
  label <- span(field_label(field, lang))
  help <- field_help(field, lang, sch)
  if (!is.null(help)) {
    label <- tooltip(
      span(class = "ctdp-field", field_label(field, lang),
           span(class = "ctdp-info ms-1", "ⓘ")),
      help, placement = "right")
  }
  layout_columns(
    col_widths = c(4, 5, 3), class = "align-items-center mb-1",
    div(class = "small fw-semibold",
        label,
        if (required) span(class = "badge bg-danger ms-1", tr("required", lang))),
    selectizeInput(id_cols, NULL, choices = cols, selected = sel, multiple = TRUE,
                   width = "100%",
                   options = list(placeholder = tr("choose_columns", lang))),
    constant_input(tbl, field, id_const, cols, lang, input, sch)
  )
}

# The constant: a list to choose from when the values are fixed, otherwise
# free text. fileMediatype starts on automatic detection when no column fits.
constant_input <- function(tbl, field, id, cols, lang, input, sch) {
  old <- isolate(input[[id]])
  if (field %in% NO_CONSTANT) {
    return(tagAppendAttributes(
      textInput(id, NULL, value = "", width = "100%", placeholder = tr("constant_none", lang)),
      .cssSelector = "input", disabled = NA))
  }
  ch <- constant_choices(tbl, field, sch, lang)
  if (is.null(ch)) {
    return(textInput(id, NULL, value = old %||% "", width = "100%",
                     placeholder = tr("constant", lang)))
  }
  if (is.null(old) || !old %in% ch) {
    old <- if (field == "fileMediatype" && !length(guess_column(field, cols))) AUTO else ""
  }
  selectInput(id, NULL, choices = ch, selected = old, width = "100%", selectize = FALSE)
}

# Source of the automatic fileMediatype: the fileName column (or filePath)
# chosen in the form, else a column that looks like a file name.
mediatype_source <- function(tbl, df, input) {
  for (f in c("fileName", "filePath")) {
    cols <- intersect(input[[map_id(tbl, f, "cols")]] %||% character(0), names(df))
    if (length(cols) == 1) return(df[[cols]])
  }
  col <- guess_column("fileName", names(df))
  if (length(col) == 1) df[[col]] else NULL
}

# Collect the field values from the form (with value replacements applied).
# Notes for the user (e.g. media types that could not be detected) are
# returned in the "messages" attribute.
mapping_args <- function(tbl, fields, df, input, enums = list(), sch = NULL, sep = "_",
                         lang = "ja") {
  args <- list()
  msgs <- character(0)
  for (f in fields$field) {
    cols <- input[[map_id(tbl, f, "cols")]]
    const <- input[[map_id(tbl, f, "const")]]
    v <- field_value(df, cols, const, f, sch, sep)
    if (is.null(v) && identical(const, AUTO) && f == "fileMediatype") {
      src <- mediatype_source(tbl, df, input)
      if (is.null(src)) {
        msgs <- c(msgs, tr("mediatype_no_source", lang))
      } else {
        v <- mediatype_from_name(src)
        bad <- unique(as.character(src[is.na(v) & !is.na(src)]))
        if (length(bad)) msgs <- c(msgs, sprintf(tr("mediatype_unknown", lang), length(bad),
                                                 paste(utils::head(bad, 3), collapse = ", ")))
      }
    }
    if (!is.null(v) && f %in% names(enums) && can_replace(f, cols)) {
      vals <- distinct_values(v)
      if (length(vals) <= MAX_DISTINCT) v <- apply_values(v, tbl, f, vals, input)
    }
    if (!is.null(v)) args[[f]] <- v
  }
  attr(args, "messages") <- msgs
  args
}

# Time zones offered in step 2 (the full list has about 600 entries).
TIMEZONES <- c("Asia/Tokyo", "UTC", "Asia/Seoul", "Asia/Shanghai", "Asia/Taipei",
               "Asia/Bangkok", "Asia/Jakarta", "Asia/Kolkata", "Europe/London",
               "Europe/Paris", "Europe/Berlin", "Africa/Nairobi", "America/New_York",
               "America/Chicago", "America/Denver", "America/Los_Angeles",
               "America/Sao_Paulo", "Australia/Sydney", "Pacific/Auckland")

# Creator output -> plain data frame for display (date-times as text, list
# columns collapsed).
as_display_table <- function(x) {
  x <- as.data.frame(x, stringsAsFactors = FALSE)
  x[] <- lapply(x, function(col) {
    if (inherits(col, "POSIXt")) return(format(col, "%Y-%m-%dT%H:%M:%S%z"))
    if (is.list(col)) return(vapply(col, function(e) paste(unlist(e), collapse = ", "), character(1)))
    col
  })
  x
}

# ---- value replacement for fields with a fixed list of values (enum) --------

RESOURCES <- c(dep = "deployments", media = "media", obs = "observations")
MAX_DISTINCT <- 100
KEEP <- "__keep__"   # keep the value as it is
EMPTY <- "__empty__" # leave the cell empty

# Camtrap DP versions and variants offered. The schemas are fetched by the app
# (through the browser under webR) and handed to the engine's TableSchema.
FLAVORS <- list(
  "1.0.2" = list(version = "1.0.2", acoustic = FALSE, suffix = "",
                 base = "https://raw.githubusercontent.com/tdwg/camtrap-dp/1.0.2/"),
  "1.0.1" = list(version = "1.0.1", acoustic = FALSE, suffix = "",
                 base = "https://raw.githubusercontent.com/tdwg/camtrap-dp/1.0.1/"),
  "1.0"   = list(version = "1.0", acoustic = FALSE, suffix = "",
                 base = "https://raw.githubusercontent.com/tdwg/camtrap-dp/1.0/"),
  "1.0.2-acoustic" = list(version = "1.0.2", acoustic = TRUE, suffix = "-acoustic",
    base = "https://raw.githubusercontent.com/camera-traps/bioacoustics/main/camtrap-dp/1.0.2/")
)
FLAVOR_CHOICES <- c("1.0.2" = "1.0.2", "1.0.1" = "1.0.1", "1.0" = "1.0",
                    "1.0.2 bioacoustics (音響)" = "1.0.2-acoustic")

get_flavor <- function(key) FLAVORS[[key %||% "1.0.2"]] %||% FLAVORS[["1.0.2"]]
schema_url <- function(fl, tbl) {
  sprintf("%s%s-table-schema%s.json", fl$base, RESOURCES[[tbl]], fl$suffix)
}
profile_url <- function(fl) sprintf("%scamtrap-dp-profile%s.json", fl$base, fl$suffix)

fetch_text <- function(u) {
  con <- url(u, encoding = "UTF-8")
  on.exit(close(con))
  paste(readLines(con, warn = FALSE), collapse = "\n")
}
fetch_json <- function(u) jsonlite::fromJSON(fetch_text(u), simplifyVector = FALSE)

# Table schemas, fetched once per version and table. The text is kept too:
# step 5 hands it to the engine as a local file (engine 2.1.0 cannot download
# schemas in the browser).
SCHEMA_CACHE <- new.env(parent = emptyenv())
SCHEMA_TEXT <- new.env(parent = emptyenv())
load_schema <- function(key, tbl) {
  id <- paste(key, tbl)
  if (!is.null(SCHEMA_CACHE[[id]])) return(SCHEMA_CACHE[[id]])
  fl <- get_flavor(key)
  txt <- fetch_text(schema_url(fl, tbl))
  sch <- getExportedValue(ENGINE, "TableSchema")$new(
    resource = RESOURCES[[tbl]], version = fl$version,
    json = jsonlite::fromJSON(txt, simplifyVector = FALSE))
  assign(id, sch, envir = SCHEMA_CACHE)
  assign(id, txt, envir = SCHEMA_TEXT)
  sch
}

# Path of a local copy of the schema text (written once per session).
schema_file <- function(key, tbl) {
  load_schema(key, tbl)
  path <- file.path(tempdir(), "ctdp-schemas", paste0(gsub("[^A-Za-z0-9.-]", "_", paste(key, tbl)), ".json"))
  if (!file.exists(path)) {
    dir.create(dirname(path), showWarnings = FALSE, recursive = TRUE)
    writeLines(SCHEMA_TEXT[[paste(key, tbl)]], path, useBytes = TRUE)
  }
  path
}

# Allowed values (enum) of each field of a table schema.
schema_enums <- function(sch) {
  out <- list()
  for (f in sch$field_names()) {
    e <- unlist(sch$field(f)$constraints$enum)
    if (length(e)) out[[f]] <- as.character(e)
  }
  out
}

# Fields offered for mapping, in schema order, with the schema's required flag.
table_fields <- function(tbl, key) {
  sch <- load_schema(key, tbl)
  f <- sch$field_names()
  data.frame(field = f, required = f %in% sch$required_field_names(),
             stringsAsFactors = FALSE)
}

# Read common date-time spellings ("2025/6/13 12:00", "2025-06-13 12:00:00",
# ISO 8601) and write ISO 8601 with the UTC offset, as Camtrap DP expects.
# Values that cannot be read are left unchanged, so validation reports them.
to_iso_datetime <- function(x, tz) {
  x <- as.character(x)
  fmts <- c("%Y-%m-%dT%H:%M:%OS", "%Y-%m-%d %H:%M:%OS", "%Y/%m/%d %H:%M:%OS",
            "%Y-%m-%d %H:%M", "%Y/%m/%d %H:%M")
  out <- x
  todo <- !is.na(x) & !grepl("[+-][0-9]{2}:?[0-9]{2}$|Z$", x)
  for (f in fmts) {
    if (!any(todo)) break
    p <- as.POSIXct(x[todo], format = f, tz = tz)
    ok <- !is.na(p)
    idx <- which(todo)[ok]
    out[idx] <- format(p[ok], "%Y-%m-%dT%H:%M:%S%z")
    todo[idx] <- FALSE
  }
  out
}

# Convert one table with the engine's schema-driven ctdp_build_table() (coerce
# to the schema types, then validate). Returns list(value, messages).
convert_table <- function(tbl, key, df, input, tz, sep = "_", lang = "ja") {
  sch <- load_schema(key, tbl)
  args <- mapping_args(tbl, table_fields(tbl, key), df, input, schema_enums(sch), sch, sep, lang)
  notes <- attr(args, "messages")
  if (!length(args)) stop("No field is mapped.")
  for (f in names(args)) {
    if (sch$field_type(f) == "datetime") args[[f]] <- to_iso_datetime(args[[f]], tz)
  }
  out <- as.data.frame(lapply(args, rep_len, length.out = nrow(df)), stringsAsFactors = FALSE)
  built <- getExportedValue(ENGINE, "ctdp_build_table")(sch, out, tz = tz)
  issues <- built$issues
  msgs <- if (is.data.frame(issues) && nrow(issues)) unique(issues$message) else character(0)
  list(value = built$data, messages = c(notes, utils::head(msgs, 20)))
}

# Value replacement is offered for one column, or for several name columns
# joined into one name (observationType).
can_replace <- function(field, cols) {
  length(cols) == 1 || (length(cols) > 1 && field == "observationType")
}

distinct_values <- function(x) {
  x <- as.character(x)
  sort(unique(x[!is.na(x) & nzchar(trimws(x))]))
}

# Common ways of writing a value (lower case) -> Camtrap DP value.
VALUE_ALIASES <- list(
  human = c("hito", "ヒト", "人", "人間", "person", "people", "homo sapiens"),
  blank = c("none", "なし", "無し", "空", "空撮影", "empty", "nothing"),
  unknown = c("unidentifiable", "unidentified", "不明", "同定不能", "unk"),
  vehicle = c("car", "車", "車両", "自動車"),
  male = c("m", "オス", "雄", "♂"),
  female = c("f", "メス", "雌", "♀"),
  adult = c("成獣", "成体", "成鳥", "ad"),
  subadult = c("亜成獣", "亜成体", "sub"),
  juvenile = c("幼獣", "幼体", "幼鳥", "juv", "子")
)

guess_value <- function(value, allowed, field) {
  v <- tolower(trimws(value))
  hit <- allowed[tolower(allowed) == v]
  if (length(hit)) return(hit[1])
  for (target in intersect(names(VALUE_ALIASES), allowed)) {
    if (v %in% tolower(VALUE_ALIASES[[target]])) return(target)
  }
  # Species names in an observation-type column usually mean an animal.
  if (field == "observationType" && "animal" %in% allowed) return("animal")
  KEEP
}

value_id <- function(tbl, field, i) sprintf("val_%s_%s_%d", tbl, field, i)

# Replacement form for one field: one row per distinct value in the column.
value_rows <- function(tbl, field, values, allowed, lang, input) {
  choices <- c(setNames(KEEP, tr("keep_value", lang)), setNames(EMPTY, tr("empty_value", lang)),
               setNames(allowed, allowed))
  tagList(lapply(seq_along(values), function(i) {
    id <- value_id(tbl, field, i)
    sel <- isolate(input[[id]]) %||% guess_value(values[i], allowed, field)
    layout_columns(
      col_widths = c(5, 7), class = "align-items-center mb-1",
      div(class = "small text-truncate", title = values[i], code(values[i])),
      selectInput(id, NULL, choices = choices, selected = sel, width = "100%")
    )
  }))
}

# Apply the replacements chosen in the form to a column.
apply_values <- function(x, tbl, field, values, input) {
  x <- as.character(x)
  out <- x
  for (i in seq_along(values)) {
    to <- input[[value_id(tbl, field, i)]] %||% KEEP
    hit <- !is.na(x) & x == values[i]
    if (to == EMPTY) out[hit] <- NA_character_
    else if (to != KEEP) out[hit] <- to
  }
  out
}

# IDs with Japanese or full-width characters: valid, but awkward for other
# tools, so step 2 warns about them. Returns one message per ID column.
id_warnings <- function(df, lang) {
  msgs <- character(0)
  for (f in grep("ID$", names(df), value = TRUE)) {
    v <- unique(stats::na.omit(as.character(df[[f]])))
    v <- v[grepl("[^ -~]", v)]  # non-ASCII first (cheap), then the exact test
    v <- v[vapply(v, has_non_roman, logical(1))]
    if (length(v)) msgs <- c(msgs, sprintf(tr("id_not_roman", lang), f, length(v),
                                           paste(utils::head(v, 3), collapse = ", ")))
  }
  msgs
}
