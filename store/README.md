# Store files

The only place for App Store and Google Play images and text. Current version: 1.8.1.
Open `catalogue.html` in a browser to see everything in upload order.

## App Store (`ios/`), languages `en-GB` and `ar-SA`

| Slot in App Store Connect | Files | Count | Size |
|---|---|---|---|
| iPhone 6.9" screenshots | `ios/<lang>/iphone` | 8 | 1320 × 2868 |
| iPad 13" screenshots | `ios/<lang>/ipad` | 8 | 2064 × 2752 |
| Header | `ios/<lang>/header.png` | 1 | 3840 × 1646 |
| Search results | `ios/<lang>/search.png` | 1 | 3840 × 2560 |
| iPhone Duo, unfolded (no slot yet) | `ios/<lang>/duo` | 8 | 1320 × 2868 |

Text: `ios/<lang>/text/` (name, subtitle, promotional_text, keywords, description, whats_new).

## Google Play (`play/`), languages `en-US` and `ar`

| Slot in Play Console (Grow > Store presence > Main store listing) | Files | Count | Size |
|---|---|---|---|
| Feature graphic | `play/<lang>/images/featureGraphic.png` | 1 | 1024 × 500 |
| Phone screenshots | `play/<lang>/images/phoneScreenshots` | 8 | 1080 × 1920 |
| 7-inch tablet screenshots | `play/<lang>/images/sevenInchScreenshots` | 8 | 1200 × 1920 |
| 10-inch tablet screenshots | `play/<lang>/images/tenInchScreenshots` | 8 | 1600 × 2560 |
| Foldable, unfolded (no slot yet) | `play/<lang>/foldable` | 8 | 1080 × 1920 |

Text: `title.txt`, `short_description.txt`, `full_description.txt`, `changelogs/<versionCode>.txt`.

## Rules

- Replace files in place. Old versions live in Git history, not in extra folders.
- Keep one changelog per language: the one for the next build.
- Don't rename folders under `play/<lang>/images`: `scripts/android/play_publish.py` reads them.
- Images are RGB PNG without alpha, numbered in upload order.
- After a change, update `catalogue.html` and this file.

Contact email for both stores: `contact_email.txt`. Google Play: "Android release" workflow, `mode=contact`. App Store: the App Review contact is set by the next `mode=submit`.
