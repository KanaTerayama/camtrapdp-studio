# Reading the input files of step 1: CSV (UTF-8 or Shift-JIS) and Excel (.xlsx, .xls).

EXCEL_EXT <- c("xlsx", "xls")
INPUT_ACCEPT <- c(".csv", ".xlsx", ".xls")

# readxl is loaded only when an Excel file is chosen, so that it is not
# downloaded at start-up in the browser. The name is kept in a variable so that
# shinylive::export() does not bundle it.
XL <- "readxl"
xl_fun <- function(name) {
  if (!length(find.package(XL, quiet = TRUE))) {
    if (is_webr()) getExportedValue("webr", "install")(XL)
    else stop("Reading Excel files needs the R package readxl.")
  }
  getExportedValue(XL, name)
}

is_excel <- function(name) tolower(tools::file_ext(name)) %in% EXCEL_EXT

# Read a CSV saved as UTF-8 (with or without BOM) or, as Excel in Japan often
# does, as Shift-JIS (CP932).
read_csv_any <- function(path) {
  for (enc in c("UTF-8-BOM", "CP932")) {
    df <- tryCatch(utils::read.csv(path, fileEncoding = enc, check.names = FALSE,
                                   stringsAsFactors = FALSE),
                   error = function(e) NULL, warning = function(w) NULL)
    if (!is.null(df)) return(df)
  }
  stop("Could not read the file as UTF-8 or Shift-JIS (CP932).")
}

excel_sheets <- function(path) xl_fun("excel_sheets")(path)

# Sheet to choose first: one whose name matches the table, otherwise the first.
SHEET_NAMES <- list(
  dep = c("deployments", "deployment", "設置情報", "設置"),
  media = c("media", "メディア"),
  obs = c("observations", "observation", "観察記録", "観察")
)
guess_sheet <- function(sheets, slot) {
  hit <- sheets[tolower(sheets) %in% tolower(SHEET_NAMES[[slot]])]
  if (length(hit)) hit[1] else sheets[1]
}

# Read one sheet. Cells formatted as dates or times come from readxl as
# date-times in UTC holding the clock time shown in Excel. They are written back
# as text, as they would appear in a CSV, so that step 2 treats both alike:
#   date and time -> "2025-06-13 12:00:00"
#   date only     -> "2025-06-13"
#   time only     -> "12:00:00" (Excel stores it on the day 1899-12-31)
read_excel_sheet <- function(path, sheet) {
  df <- xl_fun("read_excel")(path, sheet = sheet, guess_max = 10000,
                             .name_repair = "unique_quiet")
  df <- as.data.frame(df, stringsAsFactors = FALSE)
  for (n in names(df)) {
    if (inherits(df[[n]], c("POSIXct", "Date"))) df[[n]] <- excel_datetime_text(df[[n]])
  }
  df
}

excel_datetime_text <- function(x) {
  if (inherits(x, "Date")) return(format(x, "%Y-%m-%d"))
  ok <- !is.na(x)
  d <- format(x, "%Y-%m-%d", tz = "UTC")
  tm <- format(x, "%H:%M:%S", tz = "UTC")
  out <- if (any(ok) && all(d[ok] == "1899-12-31")) {
    tm
  } else if (all(tm[ok] == "00:00:00")) {
    d
  } else {
    paste(d, tm)
  }
  out[!ok] <- NA_character_
  out
}

# Read an uploaded file (as given by fileInput) as a data frame.
read_input <- function(file, sheet = NULL) {
  if (is_excel(file$name)) read_excel_sheet(file$datapath, sheet)
  else read_csv_any(file$datapath)
}
