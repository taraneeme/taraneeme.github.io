# Taraneem (ترانيم ومدائح) – project memory
_Last updated: 2026-12-31_

## What it is
Arabic hymns app: 731 hymns under 27 letters, from Father Daniel's book «ترانيم ومدائح منتخبة» (Word + PDF).
Separate from the older Hymns app (arhymns); same structure. Site: https://taraneeme.github.io/ · Android package: io.github.taraneem

## Files
- `site/` website (index.html, app.css, app.js, hymns.js = data, fonts, images)
- `android/` extras for the APK only (floating buttons, pinch zoom); never put them on the website
- `tools/single.py` makes the offline PC folder (HTML + icon + .bat)
- `tools/android_project.sh`, `tools/package.sh` used by the APK build
- `VERSION` the version; also change it in site/index.html (settings panel, Arabic digits)
- To update: upload `Taraneem-repo.zip` (same folders, without .github) to the main page; pages.yml unpacks it, removes it and publishes
- `.github/workflows/pages.yml` publishes site/ · `apk.yml` (run by hand) builds APK + PC zip in one release
- Signing key: repository secret APP_KEYSTORE ("password:base64"). Never replace it, or updates will not install.

## Decisions
- Theme olive and gold; hymn titles blue, chorus red as in the book
- Icon: King David with the harp (picture supplied by Father)
- Each hymn on its own page, same rows, columns, colours and sizes as the book; kashida justification on display only
- Index slides from the right; each letter drops its hymns
- No font-type or line-spacing options: they would break the book layout
- No IIS packages. APK file name ends with the version: Taraneem-1.0.apk

## Text corrections against the PDF
- Rows realigned: السلام لك يا ميخائيل، سبعة أنوار مضيئة، نظرة عينيه على الصليب، يا نفسي زمانك انقضى، جاء جاء الملاك
- Separated (their titles were plain text in Word): اسمع يا خاطي اسمع، اسمعوا يا شعب المسيح، إن أنسى حبك يا صهيون، ما لم تباركني ربي، مهما ضعفي امتلكني

## Status
- 1.0 released 2026-12-31: website live, release v1.0 has Taraneem-1.0.apk + Taraneem-PC-1.0.zip
- Not yet tried on a real phone (swipe index, install, rotation)
- The key secret was saved in GitHub as APP_KEYTORE (missing S); apk.yml accepts both names
- Known: with + the hymn gets wider than the phone screen and scrolls sideways; the floating buttons cover two letters on the home page (they can be dragged)
