# How to use CamtrapDP Studio

CamtrapDP Studio converts camera-trap or acoustic survey data (CSV or Excel files) to
[Camtrap DP](https://camtrap-dp.tdwg.org/), an international data exchange format.
It runs in your web browser; you do not need to install R or any other software.

> **This is a prototype.** Screens and steps may change.

## Videos

Each of the steps "1. Load data" to "5. Validate and save" starts with a short video (20-40 seconds).
The videos have English and Japanese subtitles, which you can switch in the menu at the bottom right of the video ("⋮" or the subtitles button). There is no sound.

The figures and videos on this page use sample data. The sample data were generated at random and have no ecological meaning.
The maps in the figures and videos are [GSI Tiles](https://maps.gsi.go.jp/development/ichiran.html) of the Geospatial Information Authority of Japan, with the camera locations added (source: Geospatial Information Authority of Japan).

## What you need

| Item | Description |
|---|---|
| Web browser | A recent version of Microsoft Edge, Google Chrome, Safari or Firefox |
| Internet connection | Used to start the app, to fetch the Camtrap DP schemas, and for taxon matching (GBIF) |
| Deployments | Location (latitude/longitude) and period of each camera (or recorder) |
| Observations | Scientific name, date and time, count, etc. of the recorded animals |
| Media | File names and timestamps of the photos, videos or sound files. Can be made from the observations table if you have no separate table |

Tables can be CSV files (UTF-8, or Shift-JIS as saved by Excel in Japan) or Excel files (.xlsx, .xls).

## How your data are handled

Your data are processed only inside your web browser and are not uploaded to any server.
The only exception: in "4. Match taxa", the scientific names (and nothing else) are sent to
the GBIF (Global Biodiversity Information Facility) name-matching service, the [species match API](https://techdocs.gbif.org/en/openapi/v1/species) (`https://api.gbif.org/v1/species/match`).
The zip file you save is stored only on your computer.

## Overview

| Step | What you do |
|---|---|
| 1. Load data | Load the three tables and check their contents and the locations |
| 2. Map columns | Match the columns to the Camtrap DP fields and convert each table |
| 3. Metadata | Enter information about the whole package: project, contributors, licences |
| 4. Match taxa | Match the scientific names against the GBIF taxonomy |
| 5. Validate and save | Check the package against Camtrap DP and save it as a zip file |

Once a file is loaded, the step tabs 1–5 show ☐, which turns into ☑ when the step is complete.
In steps 1–4, a "Next" button appears when the step is complete and takes you to the next step.

Switching the language keeps your data and input. Closing or reloading the page loses them,
so save the result in "5. Validate and save".

## The screen

![The screen](manual/overview_en.png)

| No. | Name | Description |
|---|---|---|
| 1 | Step tabs | Go through steps 1–5 in order. Once files are loaded, finished steps get ☑. Tab 0 is news, 6 this page, 7 notes before you use the app and 8 the desktop version |
| 2 | Language | Switch between Japanese and English |
| 3 | Status | The app is ready when the green "Conversion engine ready" message appears |
| 4 | Input files | Choose the table files. The bar under a file turns green when it has been read |
| 5 | Map | Shows the latitude/longitude points of the deployments on a GSI map |
| 6 | Counts | Number of rows in each table and number of locations on the map |
| 7 | Data preview | Shows the first 10 rows of each table |

## 1. Load data

<video class="ctdp-video" controls preload="metadata" src="../manual/step1_en.webm">
<track kind="subtitles" srclang="en" label="English" src="../manual/step1_en.en.vtt" default>
<track kind="subtitles" srclang="ja" label="日本語" src="../manual/step1_en.ja.vtt">
</video>

![Input files](manual/step1_inputs_en.png)

1. Click "Browse" under **Deployments** and choose the file.
2. Choose the **Observations** file.
3. Choose the **Media** file. If the media information (file names, dates and times) is in the observations table
   and you have no separate media table, tick "This file also holds the media information" under the observations.
   The media table is then made from the observations table.
4. For an Excel file, choose the **sheet** (it is chosen from the sheet names automatically).
   CSV files have no sheets, so the sheet list is greyed out.

When a file has been read, the bar under it turns green and shows the number of rows, e.g. "Loaded: 388 rows"
(red if the file could not be read). The locations appear on the map and the counts are filled in.
Use "Data preview" at the bottom to check the column names and look for garbled characters, then press
"Next: 2. Map columns". The button can be pressed once all three tables are loaded.

![Data preview](manual/step1_preview_en.png)

## 2. Map columns

<video class="ctdp-video" controls preload="metadata" src="../manual/step2_en.webm">
<track kind="subtitles" srclang="en" label="English" src="../manual/step2_en.en.vtt" default>
<track kind="subtitles" srclang="ja" label="日本語" src="../manual/step2_en.ja.vtt">
</video>

First check three settings at the top:

- **Camtrap DP version**: unless you need an older one, keep the latest, `1.0.2`. For acoustic data, choose `1.0.2 bioacoustics`.
  Changing the version after converting clears the converted tables (the chosen columns are kept; press "Convert this table" again).
- **Time zone** of the recorded dates and times (Asia/Tokyo in Japan).
- **Separator for joined columns**: a field with two or more columns gets their values joined with this character
  (e.g. a mediaID made from the SD card number and the file name). Choose "_", "-", "." or none.
  Characters that cause errors when the data are read by other tools, such as commas and spaces, are not offered.
  Scientific names and date-times are always joined with a space.

Then, for each table (tabs deployments, media, observations), choose which column to use for each Camtrap DP field.

1. Choose a column under "Column(s)", or set a value under "Or a constant" if it is the same for all rows.
   For fields with fixed values (capture method, observation level, TRUE / FALSE fields, ...), the constant is chosen from a list.
   Fields marked "required" must be set. Optional fields are under "Other fields (optional)".
2. Move the cursor over a field name to see what it means and how to set it.
3. Give dates and times as one date-time column, or as a date column and a time column.
4. **Media type (fileMediatype)** starts on "Automatic (from the file extension)": image/jpeg, video/mp4 and so on
   are taken from the extension in the file name (or file path) column. A warning is shown if an extension is not recognised.
5. **favorite, lifeStage, sex and cameraSetupType** differ from one file or observation to the next, so they cannot take a constant.
   Choose a column if your data have one.
6. **scientificName** must hold one name, the lowest taxon identified.
   - If the names are in one column, choose that column.
   - If the genus and the species epithet are in separate columns, choose both, **genus first**.
   - If some rows are identified to species and others only to genus or family, choose the rank columns
     from the higher rank down, e.g. **family, genus, species**. Each row gets the lowest rank filled in
     (e.g. "Vulpes vulpes", "Mustelidae").
   - Do not join class, order, family etc. into one name: the higher taxa are filled in by "4. Match taxa".
7. If you have no **observation type (observationType)** column, you can choose the scientific-name columns (genus, species, ...).
   Rows with a name become animal (human for Homo sapiens) under "Replace values".
   Rows without a name cannot be told apart (blank, vehicle, ...), so they are left empty.
   If you also recorded blanks and the like, add an observation-type column to your data.
8. For fields with fixed values (observation type, sex, life stage, ...) mapped to a column, choose the Camtrap DP value
   for each value in your data under "Replace values". Common spellings (e.g. hito -> human) are chosen automatically.
9. Press "Convert this table". "Converted" means it is done; read any warnings shown.
   Converting a table again asks before overwriting the previous result.

IDs (deploymentID, mediaID, observationID, ...) are best kept to Latin letters, digits, "-" and "_".
IDs with Japanese or full-width characters are allowed by the standard, but other tools may not handle them well, so the conversion shows a warning.

When all three tables are converted, a "Next: 3. Metadata" button appears at the bottom.

## 3. Metadata

<video class="ctdp-video" controls preload="metadata" src="../manual/step3_en.webm">
<track kind="subtitles" srclang="en" label="English" src="../manual/step3_en.en.vtt" default>
<track kind="subtitles" srclang="ja" label="日本語" src="../manual/step3_en.ja.vtt">
</video>

Enter information about the whole data package (written to datapackage.json). "Status" on the right shows which required items are filled in.

- **Project**: title, sampling design, capture method, individual animals, observation level, and so on.
  - The sampling design is how the camera locations were chosen. Cameras aimed at features such as game trails or water holes
    are "targeted", with or without bait. Whether bait was used is recorded in the deployments (baitUse).
- **Contributors**: name (person or organization), e-mail, role, organization, web page. At least one is needed.
  - Enter names and organizations in **Latin letters** (e.g. Taro Yamada). Japanese or full-width characters are marked "Fix" and block saving.
  - Many contributors can be imported with "Import from CSV / Excel". "Template (CSV)" shows the columns:
    title, email, role, organization, path (Japanese column names also work).
- **Data package**: title, description, keywords, recommended citation (optional).
  These may be in Japanese. When publishing the data with a paper, or on GBIF for users abroad, English (or English and Japanese) is recommended.
- **Licenses**: for the data (CSV files) and for the media files.
- Spatial and temporal coverage are computed from the converted deployments. Taxonomic coverage comes from "4. Match taxa".

When the required items are in, a "Next: 4. Match taxa" button appears under "Status".

## 4. Match taxa

<video class="ctdp-video" controls preload="metadata" src="../manual/step4_en.webm">
<track kind="subtitles" srclang="en" label="English" src="../manual/step4_en.en.vtt" default>
<track kind="subtitles" srclang="ja" label="日本語" src="../manual/step4_en.ja.vtt">
</video>

Matches the scientific names of the observations against the GBIF Backbone Taxonomy, using the GBIF [species match API](https://techdocs.gbif.org/en/openapi/v1/species) (`https://api.gbif.org/v1/species/match`).

1. Each distinct name is shown in one row. You can correct "Name to match".
   - If the value in your data is a common name (e.g. a Japanese name), enter the scientific name under "Name to match". The original value is kept as the Japanese name.
2. Press "Match with GBIF". The result shows the matched taxon (link to GBIF, rank, class, order, family).
   - **Not found**: if the name may be misspelt, "Did you mean:" shows a suggestion; press it to use it, then match again.
   - **Synonym**: GBIF uses another name for the same organism. To keep the name consistent with the GBIF taxonomy,
     press "Change to (GBIF name)" and match again. The saved data then use a name that differs from your original data;
     keep this in mind when publishing, e.g. as a data paper. If you keep your name, it is linked to the GBIF ID of the synonym as registered in GBIF.
3. The matched names are also written to the scientificName column of the observations when you save.
4. When every name has been matched, a "Next: 5. Validate and save" button appears to the right of "Match with GBIF"
   (names not found in GBIF do not stop you; they are shown as warnings in step 5).

A warning above the table appears when the names look incomplete (e.g. only the genus or only the epithet was mapped).

## 5. Validate and save

<video class="ctdp-video" controls preload="metadata" src="../manual/step5_en.webm">
<track kind="subtitles" srclang="en" label="English" src="../manual/step5_en.en.vtt" default>
<track kind="subtitles" srclang="ja" label="日本語" src="../manual/step5_en.ja.vtt">
</video>

1. Press "Check". The app builds the data package and checks:
   - that the three tables are converted;
   - that the required metadata are filled in and contributor names are in Latin letters;
   - the taxon matching (names not matched yet or not found in GBIF are shown as warnings);
   - the relations between the tables (e.g. each deploymentID of the observations exists in the deployments) and the metadata against the Camtrap DP profile.
2. Issues are listed on the right. If there are errors, fix them in the step concerned and press "Check" again.
3. With no errors, press "Save as zip". The zip file holds datapackage.json and the three CSV files.
4. If you change anything after the check, press "Check" again before saving.

The CSV files are saved in UTF-8. Opening them in Excel by double-clicking may show Japanese text garbled (the data themselves are fine).
To view them in Excel, use Data > From Text/CSV, choose the file and select "65001: Unicode (UTF-8)" as the file origin.

Frictionless (Python) validation is not available in the browser. Before publishing, a final check with
`validate_frictionless()` of the R package [R2camtrapdp](https://github.com/kfukasawa37/R2camtrapdp) is recommended.

## FAQ

**No points appear on the map.**
Check that the deployments table has columns named `latitude` / `longitude` (or `lat` / `lon`).
Columns with other names can still be matched in "2. Map columns".

**Characters are garbled.**
Save the CSV again as UTF-8 and reload it. In Excel, use "Save As" and choose "CSV UTF-8 (Comma delimited)".
You can also load the Excel file (.xlsx) itself.

**The saved CSV files look garbled in Excel.**
They are saved in UTF-8, which Excel may misread when the file is opened by double-clicking. The data are fine.
In Excel, use Data > From Text/CSV and select "65001: Unicode (UTF-8)" as the file origin.

**"Could not load the conversion engine" is shown.**
Check your internet connection and reload the page.

**I only have common names.**
Enter the scientific name for each common name in "4. Match taxa". The original name is kept in datapackage.json as a vernacular name.

**Are my data saved?**
Loaded data and input are lost when you close or reload the page. Save the result in "5. Validate and save".

---

- The text, figures and videos on this page are licensed under the [Creative Commons Attribution 4.0 International License (CC BY 4.0)](https://creativecommons.org/licenses/by/4.0/). You may copy, adapt and redistribute them if you credit the source (How to use CamtrapDP Studio). The maps shown in the figures and videos are not covered by CC BY 4.0; they are subject to the terms of use of the Geospatial Information Authority of Japan.
- Source of the maps: [GSI Tiles](https://maps.gsi.go.jp/development/ichiran.html), Geospatial Information Authority of Japan, with the camera locations added
- Data in the figures and videos: sample data generated at random (no ecological meaning)
