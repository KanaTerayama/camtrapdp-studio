#!/bin/bash
# CamtrapDP Studio trial: start the local server and open the browser (macOS).
cd "$(dirname "$0")"
if command -v python3 >/dev/null 2>&1; then
  exec python3 serve.py
elif command -v Rscript >/dev/null 2>&1; then
  open "http://localhost:7447/"
  exec Rscript -e "httpuv::runStaticServer('app', port = 7447, browse = FALSE)"
else
  echo "Python 3 または R が見つかりませんでした。どちらかをインストールしてから、もう一度お試しください。"
  read -r -p "Enter キーで閉じます"
fi
