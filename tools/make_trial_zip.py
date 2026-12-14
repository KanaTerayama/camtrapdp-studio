"""Make a zip of the built site for an in-house trial (no web publishing needed).

Run `Rscript tools/build.R` first; this packs site/ with the launch scripts in
tools/trial and the sample data in tools/sample into dist/.

    python tools/make_trial_zip.py
"""
import datetime
import re
import subprocess
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SITE = ROOT / "site"
TRIAL = ROOT / "tools" / "trial"
SAMPLE = ROOT / "tools" / "sample"
DIST = ROOT / "dist"
BOM = "﻿"


def version_line():
    app_r = (ROOT / "app" / "app.R").read_text(encoding="utf-8")
    ver = re.search(r'APP_VERSION <- "([^"]+)"', app_r).group(1)
    git = ["git", "-C", str(ROOT)]
    commit = subprocess.run(git + ["rev-parse", "--short", "HEAD"],
                            capture_output=True, text=True).stdout.strip()
    dirty = subprocess.run(git + ["status", "--porcelain", "app"],
                           capture_output=True, text=True).stdout.strip()
    today = datetime.date.today().isoformat()
    return f"版：{ver}（{today} 作成、commit {commit}{' + 未コミットの変更' if dirty else ''}）"


def text(path, crlf=False, bom=False, version=None):
    s = path.read_text(encoding="utf-8").replace("\r\n", "\n")
    if version:
        s = s.replace("{{VERSION}}", version)
    if crlf:
        s = s.replace("\n", "\r\n")
    return ((BOM if bom else "") + s).encode("utf-8")


def add_bytes(z, name, data, executable=False):
    info = zipfile.ZipInfo(name, date_time=datetime.datetime.now().timetuple()[:6])
    info.compress_type = zipfile.ZIP_DEFLATED
    info.external_attr = (0o100755 if executable else 0o100644) << 16
    z.writestr(info, data)


def main():
    if not (SITE / "index.html").exists():
        raise SystemExit("site/ がありません。先に Rscript tools/build.R を実行してください。")
    DIST.mkdir(exist_ok=True)
    stamp = datetime.date.today().strftime("%Y%m%d")
    top = f"CamtrapDP-Studio-trial-{stamp}"
    out = DIST / f"{top}.zip"
    ver = version_line()
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        add_bytes(z, f"{top}/はじめにお読みください.txt",
                  text(TRIAL / "README_ja.txt", crlf=True, bom=True, version=ver))
        add_bytes(z, f"{top}/start_Windows.bat", text(TRIAL / "start_Windows.bat", crlf=True))
        add_bytes(z, f"{top}/server.ps1", text(TRIAL / "server.ps1", crlf=True, bom=True))
        add_bytes(z, f"{top}/start_Mac.command", text(TRIAL / "start_Mac.command"), executable=True)
        add_bytes(z, f"{top}/serve.py", text(TRIAL / "serve.py"))
        for f in sorted(SAMPLE.rglob("*")):
            if f.is_file():
                z.write(f, f"{top}/sample/{f.relative_to(SAMPLE).as_posix()}")
        for f in sorted(SITE.rglob("*")):
            if f.is_file():
                # Already-compressed files are stored as they are.
                kind = zipfile.ZIP_STORED if f.suffix in {".gz", ".tgz", ".webm", ".woff2", ".png"} else zipfile.ZIP_DEFLATED
                z.write(f, f"{top}/app/{f.relative_to(SITE).as_posix()}", compress_type=kind)
    print(f"{out}  ({out.stat().st_size / 2**20:.0f} MB)")
    print(ver)


if __name__ == "__main__":
    main()
