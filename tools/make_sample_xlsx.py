"""Build tools/sample/sample.xlsx from the sample CSVs, for testing Excel input.

Each table goes on its own sheet. Date and time columns are written as real
Excel dates / times (not text), as they usually are in survey spreadsheets.
Run: python tools/make_sample_xlsx.py   (needs openpyxl)
"""
import csv, datetime as dt, pathlib
from openpyxl import Workbook

here = pathlib.Path(__file__).parent / "sample"
DATE = ("date", "startDate", "endDate")
TIME = ("time", "startTime", "endTime")
DATETIME = ("eventStart", "eventEnd")

def parse(col, v):
    if v in ("", "NA"):
        return None
    if col in DATE:
        return dt.datetime.strptime(v, "%Y/%m/%d").date()
    if col in TIME:
        return dt.datetime.strptime(v, "%H:%M:%S").time()
    if col in DATETIME:
        return dt.datetime.strptime(v, "%Y/%m/%d %H:%M:%S")
    try:
        return int(v)
    except ValueError:
        try:
            return float(v)
        except ValueError:
            return v

wb = Workbook()
wb.remove(wb.active)
for name in ("deployments", "media", "observations"):
    ws = wb.create_sheet(name)
    with open(here / f"{name}.csv", encoding="utf-8-sig", newline="") as f:
        rows = list(csv.reader(f))
    ws.append(rows[0])
    for r in rows[1:]:
        ws.append([parse(c, v) for c, v in zip(rows[0], r)])
    for i, col in enumerate(rows[0], start=1):
        fmt = {**{c: "yyyy/mm/dd" for c in DATE}, **{c: "hh:mm:ss" for c in TIME},
               **{c: "yyyy/mm/dd hh:mm:ss" for c in DATETIME}}.get(col)
        if fmt:
            for cell in ws.iter_cols(min_col=i, max_col=i, min_row=2):
                for c in cell:
                    c.number_format = fmt
wb.save(here / "sample.xlsx")
print("wrote", here / "sample.xlsx")
