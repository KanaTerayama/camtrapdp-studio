"""Make the screenshots and step videos used in the manual (app/content/manual_*.md).

Usage (after `source("tools/build.R")` has written site/):
    pip install playwright
    python tools/manual_media.py

Writes
  - app/www/manual/*.png: figures (small, bundled with the app);
  - media/manual/step<N>_<ui>.webm: one short video per step (1-5), with the
    screens in Japanese (ui = ja) or English (ui = en);
  - media/manual/step<N>_<ui>.<sub>.vtt: Japanese and English subtitles for
    each video (WebVTT, chosen in the video player).
The videos are kept out of app/ so that they are not packed into site/app.json
(which every visitor downloads at start-up); tools/build.R copies media/manual
to site/manual, and the manual refers to them as ../manual/...

Each language is recorded in one go (later steps need the data of the earlier
ones) and then cut into steps with ffmpeg (the copy that Playwright installs is
enough). Uses Microsoft Edge (installed on Windows); pass --browser chromium to
use Playwright's own Chromium instead. Re-run it whenever the screens change.
"""
import argparse
import functools
import glob
import http.server
import os
import shutil
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path

from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parent.parent
SITE = ROOT / "site"
OUT = ROOT / "app" / "www" / "manual"
VIDEO_OUT = ROOT / "media" / "manual"
SAMPLE = ROOT / "tools" / "sample"
DEP = SAMPLE / "deployments.csv"
MEDIA = SAMPLE / "media.csv"
OBS = SAMPLE / "observations.csv"
PORT = 8767

# Draws numbered red frames inside the app (figures, and highlights in videos).
JS_HELPERS = r"""
window.ctdpClear = () => document.querySelectorAll('.ctdp-ann').forEach(e => e.remove());
window.ctdpMark = (items) => {
  for (const it of items) {
    let el = document.querySelector(it.sel);
    if (el && it.up) el = el.closest(it.up);
    if (!el) continue;
    const r = el.getBoundingClientRect();
    const x = r.left + scrollX, y = r.top + scrollY;
    const box = document.createElement('div');
    box.className = 'ctdp-ann';
    Object.assign(box.style, {position: 'absolute', left: Math.max(1, x - 4) + 'px', top: Math.max(1, y - 4) + 'px',
      width: (r.width + 8) + 'px', height: (r.height + 8) + 'px', border: '3px solid #cc0000',
      borderRadius: '8px', zIndex: 9998, pointerEvents: 'none'});
    document.body.append(box);
    if (it.n) {
      const b = document.createElement('div');
      b.className = 'ctdp-ann';
      b.textContent = it.n;
      Object.assign(b.style, {position: 'absolute', left: Math.max(2, x - 16) + 'px', top: Math.max(2, y - 16) + 'px',
        width: '30px', height: '30px', borderRadius: '50%', background: '#cc0000', color: '#fff',
        font: 'bold 17px sans-serif', display: 'flex', alignItems: 'center',
        justifyContent: 'center', zIndex: 9999, pointerEvents: 'none',
        boxShadow: '0 0 0 2px #fff'});
      document.body.append(b);
    }
  }
};
true;  // the value of this script must not be a function (Playwright would call it)
"""

OVERVIEW = [
    {"n": "1", "sel": ".navbar-nav"},
    {"n": "2", "sel": "#lang"},
    {"n": "3", "sel": "#engine_status .alert"},
    {"n": "4", "sel": "#f_dep", "up": ".card"},
    {"n": "5", "sel": "#dep_map", "up": ".card"},
    {"n": "6", "sel": ".bslib-value-box", "up": ".bslib-grid"},
    {"n": "7", "sel": "#preview", "up": ".card"},
]
INPUTS = [
    {"n": "1", "sel": "#f_dep", "up": ".form-group"},
    {"n": "2", "sel": "#f_obs", "up": ".form-group"},
    {"n": "3", "sel": "#media_same", "up": ".form-group"},
    {"sel": "#f_media", "up": ".form-group"},
]

# Column mapping of the sample data (tools/sample) used in the videos.
MAPPING = {
    "dep": {"cols": {"deploymentID": ["deploymentID"], "latitude": ["latitude"],
                     "longitude": ["longitude"], "locationID": ["locationID"],
                     "deploymentStart": ["startDate", "startTime"],
                     "deploymentEnd": ["endDate", "endTime"]},
            "const": {}},
    "media": {"cols": {"mediaID": ["SDcardID", "filename"], "deploymentID": ["deploymentID"],
                       "timestamp": ["date", "time"], "filePath": ["filename"]},
              "const": {"filePublic": "FALSE"}},  # fileMediatype: automatic
    "obs": {"cols": {"observationID": ["obsID"], "deploymentID": ["deploymentID"],
                     "mediaID": ["SDcardID", "filename"], "eventStart": ["eventStart"],
                     "eventEnd": ["eventEnd"], "scientificName": ["genus", "species"],
                     "count": ["individualCount"]},
            "const": {"observationLevel": "media", "observationType": "animal"}},
}

# Subtitles: one entry per caption, in both languages.
CAPTIONS = {
    # 1. Load data
    "s1_ready":   ("緑色の表示が出たら、変換エンジンの準備ができています",
                   "The app is ready when the green message appears"),
    "s1_dep":     ("設置情報（deployments）のファイルを選びます（CSV または Excel）",
                   "Choose the deployments file (CSV or Excel)"),
    "s1_obs":     ("観察記録（observations）のファイルを選びます",
                   "Choose the observations file"),
    "s1_media":   ("メディア（media）のファイルを選びます。観察記録に入っている場合はチェックを入れます",
                   "Choose the media file, or tick the box if the observations file holds the media"),
    "s1_bar":     ("読み込みが終わると、バーが緑色になり、行数が表示されます",
                   "Once a file is read, its bar turns green and shows the number of rows"),
    "s1_map":     ("設置地点が地図に表示され、各表の行数が出ます",
                   "The locations appear on the map, with the number of rows of each table"),
    "s1_preview": ("下の表で、各ファイルの先頭10行を確認できます",
                   "The table below shows the first 10 rows of each file"),
    "s1_lang":    ("右上で日本語と英語を切り替えられます。入力した内容はそのまま残ります",
                   "Switch between Japanese and English at the top right; your input is kept"),
    "s1_next":    ("終わった手順のタブには ☑ が付きます。「次へ」で次の手順に進みます",
                   "Finished steps get ☑ on their tab; \"Next\" takes you to the next step"),
    # 2. Map columns
    "s2_settings": ("はじめに、Camtrap DP のバージョン、タイムゾーン、列をつなぐ区切り文字を確認します",
                    "First check the Camtrap DP version, the time zone and the separator for joined columns"),
    "s2_intro":   ("表ごとに、Camtrap DP の項目に使う列を選びます",
                   "For each table, choose which column to use for each Camtrap DP field"),
    "s2_cols":    ("「使う列」で列を選びます。赤い「必須」の項目は必ず指定します",
                   "Choose a column under \"Column(s)\"; fields marked \"required\" must be set"),
    "s2_datetime": ("日時は「日付」と「時刻」の2列を選んでも指定できます",
                    "A date-time can also be given as a date column and a time column"),
    "s2_convert": ("「この表を変換」を押します",
                   "Press \"Convert this table\""),
    "s2_result":  ("変換できると、結果の先頭5行が表示されます。注意が出たら内容を確認します",
                   "The first 5 rows of the result are shown; read any warnings"),
    "s2_media":   ("media も同じように対応付けます。すべての行で同じ値なら、固定値を一覧から選びます",
                   "Map the media table the same way; choose a constant from the list when it is the same for all rows"),
    "s2_mediatype": ("ファイルの形式は、ファイル名の拡張子から自動で判別できます",
                     "The media type can be taken from the file extension automatically"),
    "s2_obs":     ("observations では、学名に「属」と「種小名」の2列を、上の階級から順に選べます",
                   "For the observations, choose genus and species epithet for scientificName, higher rank first"),
    "s2_values":  ("使える値が決まっている項目は、「値の置き換え」で Camtrap DP の値を選びます",
                   "For fields with fixed values, choose the Camtrap DP value under \"Replace values\""),
    "s2_done":    ("3つの表すべてを変換すると、「次へ」ボタンが表示されます",
                   "When all three tables are converted, the \"Next\" button appears"),
    # 3. Metadata
    "s3_intro":   ("データパッケージ全体の情報（メタデータ）を入力します",
                   "Enter information about the whole data package (metadata)"),
    "s3_project": ("調査プロジェクトの名前や、サンプリング方法などを入力します",
                   "Enter the project title, sampling design and so on"),
    "s3_roman":   ("作成者・関係者の名前と所属は、ローマ字で入力します。日本語のままでは保存できません",
                   "Enter contributor names and organizations in Latin letters; Japanese blocks saving"),
    "s3_fixed":   ("ローマ字に直すと、注意が消えます",
                   "The warning disappears once the name is in Latin letters"),
    "s3_import":  ("人数が多いときは、CSV / Excel から一括で読み込めます",
                   "Many contributors can be imported from a CSV or Excel file"),
    "s3_status":  ("右側の「入力の状況」で、必須の項目が入力済みかを確認できます",
                   "\"Status\" on the right shows which required items are filled in"),
    "s3_next":    ("必須の項目がそろうと、「次へ」ボタンが表示されます",
                   "When the required items are in, the \"Next\" button appears"),
    # 4. Match taxa
    "s4_intro":   ("observations の学名を、GBIF の分類体系と照合します。GBIF に送るのは学名だけです",
                   "The scientific names are matched against the GBIF taxonomy; only the names are sent"),
    "s4_table":   ("学名ごとに1行です。和名しかない場合は、「照合する学名」に学名を入力します",
                   "One row per name; if you only have a common name, enter the scientific name here"),
    "s4_match":   ("「GBIF で照合する」を押します",
                   "Press \"Match with GBIF\""),
    "s4_result":  ("一致した分類群と、綱・目・科が表示されます。リンクから GBIF のページを開けます",
                   "The matched taxon is shown with class, order and family, linked to GBIF"),
    "s4_note":    ("見つからない名前には修正の候補が、シノニムには GBIF の学名に合わせる提案が出ます",
                   "Suggestions appear for names not found, and for synonyms an offer to use the GBIF name"),
    "s4_next":    ("すべての学名を照合すると、「次へ」ボタンが表示されます",
                   "When every name has been matched, the \"Next\" button appears"),
    # 5. Validate and save
    "s5_intro":   ("最後に、データパッケージを作って検証します",
                   "Finally, build the data package and check it"),
    "s5_check":   ("「検証する」を押します",
                   "Press \"Check\""),
    "s5_result":  ("問題があれば一覧に表示されます。エラーがあれば、その手順に戻って直します",
                   "Any issues are listed; fix errors in the step concerned"),
    "s5_save":    ("エラーがなければ「zip ファイルで保存」で保存できます",
                   "With no errors, press \"Save as zip\""),
    "s5_note":    ("zip には datapackage.json と3つの CSV が入っています。CSV の文字コードは UTF-8 です",
                   "The zip holds datapackage.json and the three CSV files (UTF-8)"),
}
SUB_LANGS = ("ja", "en")


class QuietHandler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


def serve():
    handler = functools.partial(QuietHandler, directory=str(SITE))
    httpd = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), handler)
    threading.Thread(target=httpd.serve_forever, daemon=True).start()


def open_app(page, lang):
    page.goto(f"http://127.0.0.1:{PORT}/index.html")
    # shinylive may replace the iframe while it starts, so look it up again on failure.
    for _ in range(60):
        try:
            frame = page.wait_for_selector("iframe", timeout=120_000).content_frame()
            frame.wait_for_selector(".navbar", timeout=300_000)
            break
        except Exception:  # noqa: BLE001
            page.wait_for_timeout(1000)
    else:
        raise RuntimeError("The app did not start.")
    frame.evaluate(JS_HELPERS)
    return frame


def wait_ready(frame):
    frame.wait_for_selector(".alert-success, .alert-danger", timeout=300_000)


def set_lang(frame, lang):
    label = "English" if lang == "en" else "日本語"
    frame.click(f"#lang label:has-text('{label}')")
    frame.wait_for_timeout(800)


def load_files(frame):
    frame.click("a[data-value='s1']")
    frame.wait_for_timeout(800)
    frame.set_input_files("#f_dep", str(DEP))
    frame.set_input_files("#f_obs", str(OBS))
    frame.set_input_files("#f_media", str(MEDIA))
    frame.wait_for_function("document.querySelector('#n_obs')?.innerText.trim() !== '—'",
                            timeout=60_000)
    frame.wait_for_timeout(1500)  # map tiles


def figures(pw, browser_args, lang):
    browser = pw.chromium.launch(**browser_args)
    page = browser.new_page(viewport={"width": 1366, "height": 1250})
    frame = open_app(page, lang)
    wait_ready(frame)
    set_lang(frame, lang)
    load_files(frame)
    frame.evaluate(JS_HELPERS)
    frame.evaluate("(x) => ctdpMark(x)", OVERVIEW)
    page.screenshot(path=str(OUT / f"overview_{lang}.png"))
    frame.evaluate("ctdpClear()")
    frame.evaluate("(x) => ctdpMark(x)", INPUTS)
    card = frame.locator(".card", has=frame.locator("#f_dep"))
    card.screenshot(path=str(OUT / f"step1_inputs_{lang}.png"))
    frame.evaluate("ctdpClear()")
    for tab, name in [("observations", "step1_preview")]:
        frame.click(f"#preview a:has-text('{tab}')")
        frame.wait_for_timeout(500)
        frame.locator(".card", has=frame.locator("#preview")).screenshot(
            path=str(OUT / f"{name}_{lang}.png"))
    browser.close()


# ---- step videos -------------------------------------------------------------

class Recorder:
    """Keeps the times (seconds since the video started) of steps and captions."""

    def __init__(self, frame, t0):
        self.frame, self.t0 = frame, t0
        self.steps = []   # [name, start, end]
        self.cues = []    # [step, start, key]

    def now(self):
        return time.monotonic() - self.t0

    def step(self, name):
        if self.steps and self.steps[-1][2] is None:
            self.steps[-1][2] = self.now()
        self.steps.append([name, self.now(), None])

    def end(self):
        self.steps[-1][2] = self.now() + 0.5
        self.frame.wait_for_timeout(500)

    def say(self, key, ms=2800):
        self.cues.append([self.steps[-1][0], self.now(), key])
        self.frame.wait_for_timeout(ms)

    def mark(self, *items):
        """Red frames around elements; items are selectors or (selector, closest)."""
        f = self.frame
        f.evaluate("ctdpClear()")
        spec = [{"sel": i} if isinstance(i, str) else {"sel": i[0], "up": i[1]} for i in items]
        if spec:
            first = spec[0]
            f.evaluate("""(s) => { let e = document.querySelector(s.sel);
                if (e && s.up) e = e.closest(s.up) || e;
                if (e) e.scrollIntoView({behavior: 'instant', block: 'center'}); }""", first)
            f.wait_for_timeout(300)
            f.evaluate("(x) => ctdpMark(x)", spec)


# Opens the (collapsed) accordion panel that holds the element.
OPEN_PANEL = """(sel) => { const e = document.querySelector(sel);
  const item = e && e.closest('.accordion-item');
  const b = item && item.querySelector('.accordion-button');
  if (b && b.classList.contains('collapsed')) b.click(); }"""


def set_cols(f, tb, fld, cols):
    f.evaluate("([i, c]) => $('#' + i)[0].selectize.setValue(c)", [f"map_{tb}_{fld}_cols", cols])


def set_const(f, tb, fld, v):
    f.evaluate("(i) => $('#' + i)[0].selectize.clear()", f"map_{tb}_{fld}_cols")
    sel = f"#map_{tb}_{fld}_const"
    if f.locator(sel).evaluate("e => e.tagName") == "SELECT":  # fixed values: a list
        f.select_option(sel, v)
    else:
        f.fill(sel, v)
        f.press(sel, "Tab")


def open_table(f, tb):
    f.locator(f"a[data-value='{tb}']:visible").first.click()
    f.wait_for_selector(f"#convert_{tb}", timeout=120_000)
    f.wait_for_timeout(1500)


def convert(f, tb):
    f.click(f"#convert_{tb}")
    f.wait_for_selector(f"#result_{tb} .alert", timeout=120_000)
    f.wait_for_timeout(800)


def record_steps(pw, browser_args, ui):
    tmp = Path(tempfile.mkdtemp())
    browser = pw.chromium.launch(**browser_args)
    ctx = browser.new_context(viewport={"width": 1280, "height": 720},
                              record_video_dir=str(tmp),
                              record_video_size={"width": 1280, "height": 720})
    page = ctx.new_page()
    t0 = time.monotonic()
    f = open_app(page, ui)
    wait_ready(f)
    if ui == "en":
        set_lang(f, ui)
        f.evaluate(JS_HELPERS)
    r = Recorder(f, t0)

    # 1. Load data
    f.click("a[data-value='s1']")
    f.wait_for_timeout(1000)
    r.step(1)
    r.mark("#engine_status")
    r.say("s1_ready", 2500)
    for key, sel, path in [("s1_dep", "#f_dep", DEP), ("s1_obs", "#f_obs", OBS),
                           ("s1_media", "#f_media", MEDIA)]:
        r.mark((sel, ".form-group"))
        if key == "s1_media":
            r.mark((sel, ".form-group"), ("#media_same", ".form-group"))
        r.say(key, 2600 if key == "s1_media" else 2200)
        f.set_input_files(sel, str(path))
        f.wait_for_timeout(1200)
    f.wait_for_function("document.querySelector('#n_obs')?.innerText.trim() !== '—'", timeout=60_000)
    f.wait_for_timeout(800)
    r.mark(("#f_dep_progress", None), ("#f_obs_progress", None), ("#f_media_progress", None))
    r.say("s1_bar", 2800)
    r.mark(("#dep_map", ".card"), (".bslib-value-box", ".bslib-grid"))
    r.say("s1_map", 3500)
    r.mark(("#preview", ".card"))
    r.say("s1_preview", 1500)
    f.evaluate("""() => [...document.querySelectorAll('#preview a')]
        .find(a => a.textContent.trim() === 'observations')?.click()""")
    f.wait_for_timeout(2000)
    f.evaluate("ctdpClear(); window.scrollTo({top: 0})")
    r.mark("#lang")
    r.say("s1_lang", 1500)
    f.evaluate("ctdpClear()")  # the layout moves when the language changes
    set_lang(f, "ja" if ui == "en" else "en")
    f.wait_for_timeout(1500)
    set_lang(f, ui)
    f.evaluate(JS_HELPERS)
    f.wait_for_timeout(1000)
    r.mark("a[data-value='s1']")
    r.say("s1_next", 1600)  # the caption stays while the button is shown
    f.locator("#next1").scroll_into_view_if_needed()
    f.wait_for_timeout(300)
    r.mark("#next1")
    f.wait_for_timeout(1800)
    f.evaluate("ctdpClear()")
    f.click("#next1")
    f.wait_for_timeout(800)
    r.end()

    # 2. Map columns
    f.evaluate("ctdpClear(); window.scrollTo({top: 0})")
    open_table(f, "dep")
    r.step(2)
    r.mark(("#ctdp_version", ".bslib-grid"))
    r.say("s2_settings", 3200)
    f.evaluate("ctdpClear()")
    r.say("s2_intro")
    m = MAPPING["dep"]["cols"]
    r.mark(("#map_dep_deploymentID_cols", ".shiny-input-container"))
    r.say("s2_cols", 1500)
    for fld in ["deploymentID", "latitude", "longitude", "locationID"]:
        set_cols(f, "dep", fld, m[fld])
        f.wait_for_timeout(500)
    r.mark(("#map_dep_deploymentStart_cols", ".shiny-input-container"))
    r.say("s2_datetime", 1500)
    for fld in ["deploymentStart", "deploymentEnd"]:
        set_cols(f, "dep", fld, m[fld])
        f.wait_for_timeout(700)
    r.mark("#convert_dep")
    r.say("s2_convert", 1800)
    f.evaluate("ctdpClear()")
    convert(f, "dep")
    r.mark(("#result_dep .alert", None))
    r.say("s2_result", 3200)
    f.evaluate("ctdpClear(); window.scrollTo({top: 0})")
    open_table(f, "media")
    r.say("s2_media", 1500)
    for fld, c in MAPPING["media"]["cols"].items():
        set_cols(f, "media", fld, c)
        f.wait_for_timeout(300)
    for fld, v in MAPPING["media"]["const"].items():
        set_const(f, "media", fld, v)
    r.mark(("#map_media_filePublic_const", ".shiny-input-container"))
    f.wait_for_timeout(1500)
    r.mark(("#map_media_fileMediatype_const", ".shiny-input-container"))
    r.say("s2_mediatype", 2800)
    f.evaluate("ctdpClear()")
    convert(f, "media")
    f.evaluate("ctdpClear(); window.scrollTo({top: 0})")
    open_table(f, "obs")
    for fld, c in MAPPING["obs"]["cols"].items():
        if fld != "scientificName":
            set_cols(f, "obs", fld, c)
    for fld, v in MAPPING["obs"]["const"].items():
        set_const(f, "obs", fld, v)
    # scientificName is among the optional fields, in a collapsed panel.
    f.evaluate(OPEN_PANEL, "#map_obs_scientificName_cols")
    f.wait_for_timeout(800)
    r.mark(("#map_obs_scientificName_cols", ".shiny-input-container"))
    r.say("s2_obs", 1500)
    set_cols(f, "obs", "scientificName", MAPPING["obs"]["cols"]["scientificName"])
    f.wait_for_timeout(1800)
    if f.locator("#values_obs .accordion-button").count():
        f.evaluate(OPEN_PANEL, "#values_obs .accordion-body")
        f.wait_for_timeout(800)
        r.mark(("#values_obs", None))
        r.say("s2_values", 3200)
    convert(f, "obs")
    f.wait_for_selector("#next2", timeout=30_000)
    f.locator("#next2").scroll_into_view_if_needed()
    f.wait_for_timeout(500)
    r.mark("#next2")
    r.say("s2_done", 2800)
    f.evaluate("ctdpClear()")
    f.click("#next2")
    f.wait_for_timeout(800)
    r.end()

    # 3. Metadata
    r.step(3)
    f.evaluate("ctdpClear(); window.scrollTo({top: 0})")
    f.click("a[data-value='s3']")
    f.wait_for_selector("#md_proj_title", timeout=60_000)
    f.wait_for_timeout(1500)
    r.say("s3_intro", 2500)
    r.mark(("#md_proj_title", ".card"))
    f.type("#md_proj_title", "Sample camera-trap survey", delay=40)
    f.fill("#md_proj_acronym", "SAMPLE")
    f.evaluate("() => $('#md_design')[0].selectize.setValue('targeted')")
    r.say("s3_project", 2000)
    r.mark(("#md_c1_title", ".card"))
    f.type("#md_c1_title", "山田太郎", delay=80)
    f.press("#md_c1_title", "Tab")
    f.wait_for_timeout(800)
    r.say("s3_roman", 3200)
    f.fill("#md_c1_title", "")
    f.type("#md_c1_title", "Taro Yamada", delay=60)
    f.press("#md_c1_title", "Tab")
    f.wait_for_timeout(800)
    r.say("s3_fixed", 2200)
    r.mark(("#md_c_file", ".shiny-input-container"))
    r.say("s3_import", 2600)
    f.fill("#md_title", "Sample camera-trap data")
    f.press("#md_title", "Tab")
    f.wait_for_timeout(800)
    f.evaluate("window.scrollTo({top: 0})")
    r.mark(("#md_status", ".card"))
    r.say("s3_status", 3000)
    f.wait_for_selector("#next3", timeout=30_000)
    r.mark("#next3")
    r.say("s3_next", 2600)
    f.evaluate("ctdpClear()")
    f.click("#next3")
    f.wait_for_timeout(800)
    r.end()

    # 4. Match taxa
    r.step(4)
    f.evaluate("ctdpClear(); window.scrollTo({top: 0})")
    f.click("a[data-value='s4']")
    f.wait_for_selector("#tx_match", timeout=60_000)
    f.wait_for_timeout(1200)
    r.say("s4_intro", 3000)
    r.mark((".ctdp-taxa", ".card"))
    r.say("s4_table", 3000)
    f.evaluate("ctdpClear(); window.scrollTo({top: 0})")
    r.mark("#tx_match")
    r.say("s4_match", 1800)
    f.evaluate("ctdpClear()")
    f.click("#tx_match")
    f.wait_for_function("document.querySelectorAll('[id^=tx_res_] .bg-secondary').length === 0 && "
                        "document.querySelectorAll('[id^=tx_res_] .bg-success').length > 0",
                        timeout=180_000)
    f.wait_for_timeout(1000)
    r.mark(("#tx_res_1", "td"))
    r.say("s4_result", 3200)
    f.evaluate("ctdpClear()")
    r.say("s4_note", 3500)
    f.evaluate("window.scrollTo({top: 0})")
    f.wait_for_selector("#next4", timeout=30_000)
    r.mark("#next4")
    r.say("s4_next", 2600)
    f.evaluate("ctdpClear()")
    f.click("#next4")
    f.wait_for_timeout(800)
    r.end()

    # 5. Validate and save
    r.step(5)
    f.evaluate("ctdpClear(); window.scrollTo({top: 0})")
    f.click("a[data-value='s5']")
    f.wait_for_selector("#out_check", timeout=60_000)
    f.wait_for_timeout(1200)
    r.say("s5_intro", 2200)
    r.mark("#out_check")
    r.say("s5_check", 1600)
    f.evaluate("ctdpClear()")
    f.click("#out_check")
    f.wait_for_function("document.querySelector('#out_result .alert-success, #out_result .alert-danger')",
                        timeout=180_000)
    f.wait_for_timeout(1000)
    r.mark(("#out_result", None))
    r.say("s5_result", 3200)
    f.evaluate("window.scrollTo({top: 0})")
    r.mark(("#out_save_ui", None))
    r.say("s5_save", 2600)
    f.evaluate("ctdpClear()")
    r.say("s5_note", 3200)
    r.end()

    src = page.video.path()
    ctx.close()
    browser.close()
    return Path(src), r


def ffmpeg_path():
    exe = shutil.which("ffmpeg")
    if exe:
        return exe
    base = os.environ.get("PLAYWRIGHT_BROWSERS_PATH")
    if not base:
        if os.name == "nt":
            base = Path(os.environ.get("LOCALAPPDATA", "")) / "ms-playwright"
        elif sys.platform == "darwin":
            base = Path.home() / "Library" / "Caches" / "ms-playwright"
        else:
            base = Path.home() / ".cache" / "ms-playwright"
    hits = sorted(glob.glob(str(Path(base) / "ffmpeg-*" / "ffmpeg*")))
    hits = [h for h in hits if not h.endswith((".txt", ".1"))]
    if not hits:
        raise RuntimeError("ffmpeg not found (install it, or run `playwright install ffmpeg`).")
    return hits[-1]


def vtt_time(s):
    s = max(0.0, s)
    h, rem = divmod(s, 3600)
    m, sec = divmod(rem, 60)
    return f"{int(h):02d}:{int(m):02d}:{sec:06.3f}"


def cut(src, rec, ui):
    exe = ffmpeg_path()
    VIDEO_OUT.mkdir(parents=True, exist_ok=True)
    for name, start, end in rec.steps:
        start = max(0.0, start - 0.3)
        dst = VIDEO_OUT / f"step{name}_{ui}.webm"
        subprocess.run([exe, "-y", "-loglevel", "error", "-ss", f"{start:.2f}", "-i", str(src),
                        "-t", f"{end - start:.2f}", "-an", "-c:v", "libvpx-vp9",
                        "-b:v", "0", "-crf", "38", "-row-mt", "1", "-deadline", "good",
                        "-cpu-used", "4", str(dst)], check=True)
        cues = [c for c in rec.cues if c[0] == name]
        for k, sub in enumerate(SUB_LANGS):
            lines = ["WEBVTT", ""]
            for i, (_, t, key) in enumerate(cues):
                t_end = cues[i + 1][1] if i + 1 < len(cues) else end
                lines += [str(i + 1), f"{vtt_time(t - start)} --> {vtt_time(t_end - start)}",
                          CAPTIONS[key][k], ""]
            (VIDEO_OUT / f"step{name}_{ui}.{sub}.vtt").write_text("\n".join(lines), encoding="utf-8")
        print(f"  step{name}_{ui}: {end - start:.0f} s, {dst.stat().st_size / 1e6:.1f} MB")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--browser", default="msedge", help="'msedge' (default) or 'chromium'")
    ap.add_argument("--lang", nargs="*", default=["ja", "en"])
    ap.add_argument("--no-video", action="store_true")
    ap.add_argument("--no-figures", action="store_true")
    a = ap.parse_args()
    browser_args = {"headless": True}
    if a.browser != "chromium":
        browser_args["channel"] = a.browser
    OUT.mkdir(parents=True, exist_ok=True)
    serve()
    with sync_playwright() as pw:
        for lang in a.lang:
            if not a.no_figures:
                figures(pw, browser_args, lang)
                print("figures:", lang)
            if not a.no_video:
                src, rec = record_steps(pw, browser_args, lang)
                print("videos:", lang)
                cut(src, rec, lang)
                shutil.rmtree(src.parent, ignore_errors=True)


if __name__ == "__main__":
    main()
