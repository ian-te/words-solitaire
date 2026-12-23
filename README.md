# Word Patience / Словесный пасьянс / Woordpatience

A word-sorting solitaire with no ads. Godot 4.5, GDScript, one scene, no plugins.

## Rules
- Coloured cards are categories. Put one into a free slot at the top.
- Move the words that belong to it into that slot. When all are collected the slot is free again.
- In the columns, words of the same category can be stacked. Anything may go into an empty column.
- Tap the deck for the next card. Drag cards, or tap a card and then its destination.
- Undo and hints are unlimited. Move limit and timer are optional (Settings).

## Layout
| Path | What |
|---|---|
| `scripts/game.gd` | Rules, undo, and the solver used for dealing, par and hints |
| `scripts/content.gd` | Level generator (difficulty curve in `params()`) |
| `scripts/board.gd`, `card_view.gd` | Table layout, input, card drawing |
| `scripts/main.gd`, `strings.gd` | Menu, settings, dialogs, saving, interface texts |
| `tools/content_src.txt` | **The word bank.** Edit this, then run `python3 tools/build_content.py` |
| `tools/rasterize.gd` | Turns downloaded emoji SVGs into `assets/emoji/*.png` |
| `tests/` | Headless tests: `godot --headless -s tests/test_levels.gd` and `tests/test_ui.gd` |

## Adding words or a language
Lines in `tools/content_src.txt`:
`@id|tier|tag|RU name|EN name|NL name`, then one item per line `ru;en;nl;emoji-hex;#colour` (last two optional).
`!lang|Name` starts a wordplay category that exists in one language only.
Tier 1 appears from level 1, tier 2 from level 6, wordplay from level 14. Categories sharing a tag are dealt together more often on higher levels.

## Build

The pipeline is the same as in the Squeeze repository. CI (`.github/workflows/build.yml`)
runs the tests and exports the web build and an Android APK on every push and pull
request. Each push to `main` is also published as a GitHub release (APK and zipped web
build) and the web build goes to Cloudflare Workers.

One version everywhere (`tools/ci/set_version.sh`): a manual run with "release" 1.2.3 or
a pushed tag `v1.2.3` is 1.2.3; every other build is `<series>.<run number>`, the series
being `config/version` in `project.godot`. The run number is the build number.

| What | Secrets | Set them with |
|---|---|---|
| APK signed with one key (installs over the last build) | `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD` | `tools/android/set-keystore.sh` |
| Web on Cloudflare Workers | `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID` | `deploy/cloudflare/setup-secrets.sh` |
| iPhone build to TestFlight | `APPLE_TEAM_ID`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8` | `tools/ios/set-secrets.sh` |

Without a set of secrets its job says so and is skipped (the APK gets a throwaway key).

- **TestFlight** runs only for releases: Actions > build > Run workflow with a release
  version, or push a tag. The app `xyz.iante.solitaire` must exist in App Store Connect
  first. The job revokes the development certificates the API key made, which is shared
  with other apps on the same Apple account: do not run two iPhone builds at once.
- **Public TestFlight link**: after each upload `asc-beta.yml` (`tools/ci/asc_beta.py`) adds the
  build to the external group "Public testers" (made on the first run, public link on) and
  sends it to Beta App Review; the link is printed in the run's summary. Apple wants test
  information before the first review: set the optional secrets `BETA_FEEDBACK_EMAIL` and
  `BETA_CONTACT_FIRST_NAME` / `_LAST_NAME` / `_EMAIL` / `_PHONE`, or fill in TestFlight >
  Test Information on the website once.
- **App Store page**: everything on it is in `docs/store/listing.json` (name, subtitle,
  description, keywords and links in English, Russian and Dutch; category, age rating,
  price, copyright, notes for App Review) and `docs/store/screenshots/<language>/`.
  Actions > "app store metadata" sends it all to App Store Connect
  (`tools/ci/asc_metadata.py`); `docs/store/app-store-listing.md` is the same for reading.
  Only App Privacy ("Data Not Collected") has no API and is answered on the website.
  The icon is `icon.svg` and travels with the build.
- **Website** (`site/build.py`): home, support and privacy pages plus the web game under
  `/play/`, published to GitHub Pages by the `pages` job once Settings > Pages > Source is
  set to "GitHub Actions": https://ian-te.github.io/words-solitaire/
- **Store screenshots** are the web build opened at a level with some moves already made:
  `index.html?level=12&lang=en&play=22` (402x874 at 3x gives 1206x2622).
- **Web address**: `word-patience.<subdomain>.workers.dev`; for a custom domain see
  `deploy/cloudflare/wrangler.jsonc`.

Local export needs Godot 4.5.1 with export templates (and the Android SDK for the APK):

```
godot --headless --path . --import
godot --headless --path . -s tests/test_levels.gd
godot --headless --path . --export-release "Web" build/web/index.html
godot --headless --path . --export-debug "Android" build/android/wordpatience.apk
deploy/cloudflare/deploy.sh build/web      # your own wrangler login
tools/ios/build.sh                         # on a Mac: build and install on the iPhone by cable
```

`tools/build_web.sh` and `tools/pack_embedded.py` make compact web folders for other
static hosts. Web start parameters: `index.html?level=12&lang=ru&words=nl&theme=dark`.

## Credits
Emoji graphics: Twemoji (CC BY 4.0, https://github.com/jdecked/twemoji).

Font: Nunito (SIL Open Font License, `assets/fonts/OFL.txt`). Interface icons in `assets/ui` are shared with the Sudoku game.

Levels: four difficulties of 300 deals each (`Content.params`), all open from the start; progress is kept per `difficulty:level`.
