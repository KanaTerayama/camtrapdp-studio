# Short explanations of the Camtrap DP fields, shown when the cursor is over a
# field in step 2.
#
# Japanese: based on the field definitions in Tables S2-S4 of
#   寺山佳奈・戸津久美子・深澤圭太 (2026) カメラトラップで撮影した野生動物の観察記録
#   データセットの作り方：国際標準形式Camera Trap Data Package（Camtrap DP）解説.
#   保全生態学研究 31(1): 95-108. https://doi.org/10.18960/hozen.2518
#   (appendix: https://doi.org/10.34462/0002000233)
# and the R2camtrapdp vignettes (bioacoustics fields).
# English: taken at run time from the description in the table schema itself,
# so it always matches the chosen Camtrap DP version.

FIELD_HELP_JA <- list(
  # ---- deployments ----
  deploymentID = "カメラ設置のID。設置した期間ごと、カメラ1台ごとに固有のIDにします。例：dep1",
  locationID = "調査地点を識別するID。同じ地点であれば、別の設置と同じIDでもかまいません。例：loc1",
  locationName = "カメラの設置地点の名前。",
  latitude = "設置地点の緯度（10進数、測地系 WGS84）。−90〜90。例：36.04881944",
  longitude = "設置地点の経度（10進数、測地系 WGS84）。−180〜180。例：140.1212611",
  coordinateUncertainty = "設置地点を中心とした円の半径（m、1以上）。希少種への配慮などで正確な位置を示したくないときに使います。例：100",
  deploymentStart = "カメラの稼働開始（またはメンテナンス後の再稼働）の日時。例：2024-03-01T10:15:02+09:00（日本標準時）",
  deploymentEnd = "カメラの稼働終了（またはメンテナンスでの一時停止）の日時。例：2024-10-31T22:15:58+09:00",
  setupBy = "カメラを設置した人または団体の名前。例：Taro Yamada/Hanako Tanaka",
  cameraID = "設置したカメラを識別できる番号（シリアル番号など）。例：113",
  cameraModel = "カメラのメーカーとモデル（メーカー名-モデル名）。例：Browning-BTC-5PX1080",
  cameraDelay = "撮影の後、次の動体検知までの非稼働時間（インターバル、秒）。例：5",
  cameraHeight = "地面からのカメラの高さ（m）。cameraDepth と同時には使いません。例：1.5",
  cameraDepth = "水中に設置した場合の、水面からの深さ（m）。cameraHeight と同時には使いません。例：4.8",
  cameraTilt = "カメラの垂直方向の角度（度）。−90 が下向き、0 が水平、90 が上向き。",
  cameraHeading = "カメラの水平方向の向き（度、北から時計回り）。0=北、90=東、180=南、270=西。",
  detectionDistance = "カメラが動きを検出できる最大距離（m）。カメラの前で調査者が動いて測ります。例：9.5",
  timestampIssues = "media の撮影日時に、解決できない問題がある場合に true（タイムゾーン不明、午前・午後の取り違えなど）。",
  baitUse = "誘引餌を使って撮影した場合に true。詳細は deploymentTags や deploymentComments に書きます。",
  featureType = "設置場所の特徴。roadPaved（舗装道路）、trailGame（獣道）、culvert（暗渠）、waterSource（水場）、fruitingTree（結実木）など、決められた値から選びます。",
  habitat = "設置場所の環境の簡単な説明。例：Mixed temperate low-land forest",
  deploymentGroups = "設置のグループ（空間：グリッド名など、時間：季節・年など）。key:value の形で、複数は | で区切ります。例：season:winter 2020 | grid:A1",
  deploymentTags = "設置に関する簡単な説明（設置場所の詳細、誘引餌の種類など）を | で区切って並べます。例：forest edge | bait:food",
  deploymentComments = "設置に関するコメントや注意事項。",
  # ---- media ----
  mediaID = "画像・動画・音声ファイルごとに固有のID。例：m1",
  captureMethod = "撮影の方法。動体検知（activityDetection）またはタイムラプス（timeLapse）。",
  timestamp = "ファイルの撮影日時。例：2024-03-01T10:15:02+09:00（日本標準時）",
  filePath = "ファイルにアクセスできる URL、またはデータパッケージ内の相対パス。",
  filePublic = "プライバシー保護などの理由でファイルを一般に公開しない場合は false。",
  fileName = "ファイルの名前。例：IMG0001.jpg",
  fileMediatype = "ファイルの形式（IANA のメディアタイプ）。image・video・audio と形式を / で区切ります。例：image/jpeg",
  exifData = "ファイルの EXIF データ（JSON 形式）。",
  favorite = "動物の代表的な行動が写っているなど、注目すべきファイルに true。",
  mediaComments = "ファイルに関するコメントや注意。例：corrupted file",
  # ---- observations ----
  observationID = "観察の単位（1つのファイルに写った種、または空撮影）ごとの ID。例：obs1",
  eventID = "イベント（一連の撮影をまとめたもの）の ID。イベント単位の観察（observationLevel = event）で使います。",
  eventStart = "ファイルの撮影、またはイベントの開始の日時。例：2024-03-01T10:15:02+09:00",
  eventEnd = "ファイルの撮影、またはイベントの終了の日時。例：2024-03-01T10:15:02+09:00",
  observationLevel = "観察の単位。media：ファイルごとに記録した場合。event：一定時間内の一連の撮影（イベント）ごとにまとめて記録した場合。",
  observationType = "写った対象の大まかな分類。animal（動物）、human（人）、vehicle（車両）、blank（空撮影）、unknown（不明）、unclassified（未分類）。",
  cameraSetupType = "カメラの設置作業や、機械学習用の測定（キャリブレーション）が写っている場合にだけ記載します。setup または calibration。",
  scientificName = "写った個体の学名。例：Canis lupus。",  # SCINAME_HINT is added
  count = "観察された個体数（1以上）。例：5",
  lifeStage = "個体の成長段階。adult（成体）、subadult（亜成体）、juvenile（幼体）。",
  sex = "個体の性別。female（メス）、male（オス）。",
  behavior = "個体の行動（foraging など）。複数ある場合は頻度の高い順に | で区切ります。",
  individualID = "個体識別した個体の ID。例：RD213",
  individualPositionRadius = "個体とカメラの距離（m）。距離サンプリングや REM の解析に使います。",
  individualPositionAngle = "画面上の個体の位置を角度で表したもの。負は左側、0 は中央、正は右側。",
  individualSpeed = "個体の平均移動速度（m/秒）。REM の解析に使います。",
  bboxX = "個体を囲む枠（バウンディングボックス）の左上隅の横位置。画像の幅を1とした相対値（0〜1）。",
  bboxY = "個体を囲む枠の左上隅の縦位置。画像の高さを1とした相対値（0〜1）。",
  bboxWidth = "個体を囲む枠の幅。画像の幅を1とした相対値。",
  bboxHeight = "個体を囲む枠の高さ。画像の高さを1とした相対値。",
  classificationMethod = "分類（同定）に使った方法。human（人）または machine（AI など）。",
  classifiedBy = "分類した人、または AI アルゴリズムの名前や ID。例：MegaDetector V5",
  classificationTimestamp = "分類を行った日時。例：2024-03-01T10:15:02+09:00",
  classificationProbability = "分類の確からしさ（0〜1、1 が最も確実）。人が分類した場合は、おおよその値を入れるか省略します。",
  observationTags = "観察に関する簡単な説明を key:value の形で | で区切って並べます。例：travelDirection:left",
  observationComments = "観察に関するコメントや注意。",
  # ---- bioacoustics only ----
  elevation = "設置地点の標高（m）。",
  deviceID = "録音機器を識別できる番号（シリアル番号など）。",
  deviceModel = "録音機器のメーカーとモデル（メーカー名-モデル名）。",
  devicePlatform = "機器を取り付けた場所。buoy（ブイ）、vegetation（植生）、building（建物）、structure（構造物）、pole（ポール）、unattached（固定なし）。",
  deviceDelay = "検知の後、次の検知までの非稼働時間（秒）。",
  deviceHeight = "地面からの機器の高さ（m）。deviceDepth と同時には使いません。",
  deviceDepth = "水中に設置した場合の、水面からの深さ（m）。deviceHeight と同時には使いません。",
  deviceTilt = "機器の垂直方向の角度（度）。−90 が下向き、0 が水平、90 が上向き。",
  deviceHeading = "機器の水平方向の向き（度、北から時計回り）。0=北、90=東、180=南、270=西。",
  recordingSchedule = "録音スケジュールの説明。",
  locationType = "設置場所の特徴。roadPaved（舗装道路）、trailGame（獣道）、waterSource（水場）など、決められた値から選びます。",
  duration = "音声・動画ファイルの再生時間（秒）。",
  bitDepth = "音声の1サンプルを表すビット数（8、16、24、32）。",
  samplingFrequency = "サンプリング周波数（Hz）。",
  gain = "信号の増幅量（dB）。",
  channels = "録音内の音声チャンネルの番号。",
  deviceSetupType = "機器の設置作業や、キャリブレーションが記録されている場合にだけ記載します。setup または calibration。",
  frequencyLow = "観察が当てはまる周波数の下限（Hz）。frequencyHigh より小さくします。",
  frequencyHigh = "観察が当てはまる周波数の上限（Hz）。frequencyLow より大きくします。",
  classificationConfirmation = "分類した種が、別の方法でも確認されたかどうか。"
)

# Notes added to the explanation by this app (how to map the field here).
FIELD_HINT <- list(
  ja = "日付と時刻が別の列にある場合は、2つの列を選ぶとつないで日時にします。",
  en = "If the date and the time are in separate columns, choose both columns and they are joined."
)

# Explanation of a field: Japanese from FIELD_HELP_JA, English from the schema.
# How to fill in scientificName for the GBIF matching of step 4.
SCINAME_HINT <- list(
  ja = "同定できたいちばん下の階級の学名が1つ入ります（種まで同定：「Vulpes vulpes」、科まで：「Mustelidae」）。上位の分類（綱・目・科など）は「4. 学名の照合」で GBIF から自動で入ります。科・属・種小名などが別の列にあるときは、それらの列を上の階級から順に（例：科 → 属 → 種小名）選んでください。行ごとに、値が入っているいちばん下の階級の名前が使われます（種小名は属名と組み合わせます）。",
  en = "Holds one name: the lowest taxon identified (e.g. Vulpes vulpes, or Mustelidae if identified to family). The higher taxa are filled in from GBIF in \"4. Match taxa\". If family, genus, species epithet etc. are in separate columns, select them from the higher rank down (e.g. family, genus, species): for each row the lowest rank filled in is used (an epithet is joined to the genus)."
)

# How to fill in a field whose values are fixed or that has a constant list.
CONSTANT_HINT <- list(
  filePublic = c(
    ja = "TRUE か FALSE を選択します。読み込んだデータに対応する列がある場合は、列を指定してください。すべてのファイルを一括で指定する場合は、「または固定値」の欄から選択してください。",
    en = "Choose TRUE or FALSE. If your data have a matching column, choose that column. To set all files at once, choose a value under \"Or a constant\"."),
  fileMediatype = c(
    ja = "ファイル名の拡張子から自動で取得する場合は、「または固定値」の欄で「自動（ファイル名の拡張子から判別）」を選択してください。読み込んだデータに対応する列がある場合は、列を指定してください。",
    en = "To take the type from the file extension, choose \"Automatic (from the file extension)\" under \"Or a constant\". If your data have a matching column, choose that column."),
  per_record = c(
    ja = "観察（またはファイル）ごとに値が変わる項目のため、固定値は選べません。読み込んだデータに対応する列がある場合は、列を指定してください。",
    en = "This value differs from one observation (or file) to the next, so no constant can be set. If your data have a matching column, choose that column."),
  choices = c(
    ja = "読み込んだデータに対応する列がある場合は、列を指定してください。一括で指定する場合は、「または固定値」の欄から選択してください。",
    en = "If your data have a matching column, choose that column. To set one value for all rows, choose it under \"Or a constant\"."),
  observationType = c(
    ja = "学名の列（属・種小名など）を選ぶこともできます。その場合、学名が入っている行は「値の置き換え」で animal（ヒトは human）になります。学名が空欄の行は、blank（空撮影）か vehicle（車両）かなどを判別できないため、空欄のままになります。",
    en = "You can also choose the scientific-name columns (genus, species, ...). Rows with a name then become animal (human for Homo sapiens) under \"Replace values\". Rows without a name cannot be told apart (blank, vehicle, ...), so they are left empty.")
)

field_help <- function(field, lang, sch = NULL) {
  txt <- NULL
  if (lang == "ja") txt <- FIELD_HELP_JA[[field]]
  if (is.null(txt) && !is.null(sch) && field %in% sch$field_names()) {
    txt <- sch$field(field)$description
    if (!is.null(txt)) {
      txt <- gsub("`", "", txt)
      if (nchar(txt) > 400) txt <- paste0(substr(txt, 1, 400), "…")
    }
  }
  if (is.null(txt)) return(NULL)
  if (field == "scientificName") txt <- paste(txt, SCINAME_HINT[[lang]])
  if (!is.null(sch) && field %in% sch$field_names() && sch$field_type(field) == "datetime") {
    txt <- paste(txt, FIELD_HINT[[lang]])
  }
  if (field == "observationType") txt <- paste(txt, CONSTANT_HINT$observationType[[lang]])
  kind <- if (field %in% c("filePublic", "fileMediatype")) field
    else if (field %in% NO_CONSTANT) "per_record"
    else if (!is.null(constant_choices("", field, sch, lang))) "choices"
  if (!is.null(kind)) txt <- paste(txt, CONSTANT_HINT[[kind]][[lang]])
  txt
}
