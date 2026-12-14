# CamtrapDP Studio（仮称）

[English](README.md)

CamtrapDP Studio は、カメラトラップまたは音響観測のデータを [Camtrap DP](https://camtrap-dp.tdwg.org/) 形式に
変換するアプリです。R をインストールしなくても、ウェブブラウザの中で動きます。変換の処理には
R パッケージ [R2camtrapdp](https://github.com/kfukasawa37/R2camtrapdp) を使い、
[webR](https://docs.r-wasm.org/webr/latest/) と [shinylive](https://posit-dev.github.io/r-shinylive/) でブラウザ上で動かしています。

現状：試作版です。データの読み込み、列の対応付け、メタデータの入力、学名の照合（GBIF）、検証と zip での保存（手順 1〜5）が動きます。
音響観測データ（Camtrap DP の bioacoustics 拡張）は、拡張がまだ正式公開されていないため試験的な対応です。

- データはお使いのブラウザの中だけで処理されます。学名の照合のために、学名だけを GBIF の API に送ります。
- 画面は日本語と英語に対応しています。使い方はアプリの「6. 使い方」をご覧ください。
- お問い合わせ・不具合の報告は [Issues](https://github.com/KanaTerayama/camtrapdp-studio/issues) へどうぞ（日本語で書き込めます）。
- ライセンス：プログラムは [MIT ライセンス](LICENSE)です。使い方（`app/content/manual_*.md`、`app/www/manual/`、`media/manual/`）は [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/deed.ja) です。ただし、使い方の図と動画に写っている地図の部分は対象外で、国土地理院の利用条件に従います（出典：国土地理院 地理院タイル）。`tools/sample/` の見本データはランダムに生成したもので、生態学的な意味はありません。

## 引用方法

このアプリと変換エンジンの両方を、お使いになったバージョンで引用してください（[CITATION.cff](CITATION.cff)）。

- Terayama K (2026) CamtrapDP Studio. Version 0.1.0. https://github.com/KanaTerayama/camtrapdp-studio
- Terayama K, Fukasawa K (2026) R2camtrapdp: Convert Camera Trap Dataset to 'Camtrap DP'. R package version 2.1.0. https://github.com/kfukasawa37/R2camtrapdp

## 開発

```r
# 通常の R で動かす（shiny, bslib, leaflet, commonmark, jsonlite, R2camtrapdp が必要。
# readxl と zip は必要なときに読み込みます）
shiny::runApp("app")

# ブラウザ版を site/ に書き出す
source("tools/build.R")
httpuv::runStaticServer("site")
```
