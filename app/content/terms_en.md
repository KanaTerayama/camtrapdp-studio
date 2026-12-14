# Before you use the app

CamtrapDP Studio (the "app") is a free web application published by Kana Terayama (the "operator").
Please check the following points so that you can use the app with confidence.
If this English version differs from the Japanese version, the Japanese version prevails.

## What the app does

- It converts camera-trap or acoustic survey data to the Camtrap DP format and validates the result.
- The conversion uses the R package "R2camtrapdp".

## Handling of your data

- Data that you load are processed inside the web browser on your device and are not sent to the operator's servers. The operator does not collect, store or view your data.
- The app uses the following external services. Communication with them is subject to their own terms and privacy policies.
  - Taxon matching: the [species match API](https://techdocs.gbif.org/en/openapi/v1/species) (`https://api.gbif.org/v1/species/match`) of GBIF (Global Biodiversity Information Facility). Only the scientific names in the observations are sent.
  - Maps: GSI Tiles of the Geospatial Information Authority of Japan. Map images are fetched for the area shown on the map.
  - Camtrap DP schemas: the schemas of Camtrap DP and of its bioacoustics extension, published on GitHub (raw.githubusercontent.com). None of your data are sent.
  - Delivery of the app's program: GitHub Pages, r-universe and the webR package repository.
- As with ordinary web browsing, these external services may record information such as your IP address.

## Requests to users

- Make sure that you have the rights or permissions needed to use, convert and publish the data you load.
- For information whose publication may affect organisms, ecosystems or third parties, such as the locations of rare species, decide for yourself how widely to publish it and at what precision of location.
- Check that the converted data are correct before you publish them.
- Avoid uses that place an excessive load on the services that deliver the app or on the external services, such as automated operation, or reloading the page to repeat the same taxon matching many times.

## No warranty

- The app is provided as is, with no warranty that the converted data are accurate, complete or fit for a particular purpose. The operator cannot accept responsibility for the results of using the app.
- Validation by the app does not guarantee full conformance with the Camtrap DP standard, nor acceptance by GBIF or other data publishers.
- Changes to or suspension of the external services may make some functions unavailable.
- The app may be changed, suspended or withdrawn without notice.

## Licence and rights

- The parts of the app's program written by the operator are released under the MIT License. R, webR, the R packages and other components included in the app are under their own licences (see "Software used and licenses" in "0. News").
- Rights in the converted data you create with the app belong to the rights holders of the original data. The operator claims no rights in the converted data.

## Please cite

The app uses the R package "R2camtrapdp" as its conversion engine. When you convert data with the app, please cite both R2camtrapdp and the app, with the versions you used ([CITATION.cff](https://github.com/KanaTerayama/camtrapdp-studio/blob/main/CITATION.cff)). The versions are shown under "App version" in "0. News" and at the top of the screen (conversion engine).

- Terayama K (2026) CamtrapDP Studio. Version 0.1.0. https://github.com/KanaTerayama/camtrapdp-studio
- Terayama K, Fukasawa K (2026) R2camtrapdp: Convert Camera Trap Dataset to 'Camtrap DP'. R package version 2.1.0. https://github.com/kfukasawa37/R2camtrapdp

## Contact

Questions, bug reports and feedback are welcome on GitHub Issues (in Japanese or English):

https://github.com/KanaTerayama/camtrapdp-studio/issues

Issues are public. Do not post personal information or unpublished data.

---

This page is updated as needed. Last updated: 14 December 2026
