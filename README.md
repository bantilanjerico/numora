# NUMORA – Place Value Adventure

NUMORA is a playful Flutter learning app that teaches children place value, number building, regrouping, addition and number sense through short game sessions, with a teacher dashboard, offline-first accounts and optional backend sync.

Migrated from React Native (see [docs/MIGRATION.md](docs/MIGRATION.md) and [docs/COMPARISON.md](docs/COMPARISON.md)).

| | |
|---|---|
| **Package** | `com.numora.mathfun` |
| **Version** | 1.0.22+23 |
| **SDK** | Dart `^3.14.0`, Flutter |
| **Platforms** | Android, Web |

<p align="center">
  <img src="assets/images/icon.png" alt="NUMORA app icon" width="160" />
</p>

## App Screenshots / UI Showcase

Every screen below was captured from the Flutter UI at phone size (430 × 932) with a 2× pixel ratio. Regenerate them at any time with:

```bash
flutter test test/widget/screenshot_capture_test.dart
```

### Onboarding & accounts

| | | |
|---|---|---|
| <img src="docs/screenshots/01_splash.png" width="240" /><br/>Splash | <img src="docs/screenshots/02_welcome.png" width="240" /><br/>Welcome | <img src="docs/screenshots/03_register.png" width="240" /><br/>Register |
| <img src="docs/screenshots/04_register_confirm_modal.png" width="240" /><br/>Register · confirm dialog | <img src="docs/screenshots/05_login.png" width="240" /><br/>Log in | <img src="docs/screenshots/06_teacher_login.png" width="240" /><br/>Teacher / Admin login |

### Learner home & menus

| | | |
|---|---|---|
| <img src="docs/screenshots/10_sessions.png" width="240" /><br/>The 8 Sessions | <img src="docs/screenshots/11_sessions_scrolled.png" width="240" /><br/>Sessions · scrolled | <img src="docs/screenshots/12_profile.png" width="240" /><br/>Profile |
| <img src="docs/screenshots/13_progress.png" width="240" /><br/>Progress | <img src="docs/screenshots/14_settings.png" width="240" /><br/>Settings | <img src="docs/screenshots/15_achievements.png" width="240" /><br/>Achievements |
| <img src="docs/screenshots/16_rewards.png" width="240" /><br/>Rewards |  |  |

### Learning activities

| | | |
|---|---|---|
| <img src="docs/screenshots/20_activity_intro.png" width="240" /><br/>Activity intro | <img src="docs/screenshots/21_difficulty.png" width="240" /><br/>Difficulty picker | <img src="docs/screenshots/22_place_value_discover.png" width="240" /><br/>Place Value · Discover |
| <img src="docs/screenshots/23_place_value_explore.png" width="240" /><br/>Place Value · Explore | <img src="docs/screenshots/24_place_value_practice.png" width="240" /><br/>Place Value · Practice | <img src="docs/screenshots/25_place_value_play.png" width="240" /><br/>Place Value · Play |
| <img src="docs/screenshots/26_build_learn.png" width="240" /><br/>Build the Number · Learn | <img src="docs/screenshots/27_build_explore.png" width="240" /><br/>Build the Number · Explore | <img src="docs/screenshots/28_build_simulate.png" width="240" /><br/>Build the Number · Simulate |
| <img src="docs/screenshots/29_build_play.png" width="240" /><br/>Build the Number · Play | <img src="docs/screenshots/30_whats_my_number.png" width="240" /><br/>What's My Number? | <img src="docs/screenshots/31_place_value_challenge.png" width="240" /><br/>Place Value Challenge |
| <img src="docs/screenshots/32_addition_game.png" width="240" /><br/>Add Numbers | <img src="docs/screenshots/33_falling_numbers.png" width="240" /><br/>Falling Numbers | <img src="docs/screenshots/34_regrouping_stages.png" width="240" /><br/>Regrouping Fun · Stages |
| <img src="docs/screenshots/35_regrouping_fun.png" width="240" /><br/>Regrouping Fun | <img src="docs/screenshots/36_number_race.png" width="240" /><br/>Number Race |  |

### Teacher area & dialogs

| | | |
|---|---|---|
| <img src="docs/screenshots/40_teacher_dashboard.png" width="240" /><br/>Teacher dashboard | <img src="docs/screenshots/41_teacher_student.png" width="240" /><br/>Teacher · student view | <img src="docs/screenshots/42_teacher_signout_modal.png" width="240" /><br/>Sign-out dialog |
| <img src="docs/screenshots/43_game_over_modal.png" width="240" /><br/>Game-over dialog |  |  |

## The eight learning sessions

| # | Session | What the child does |
|---|---------|---------------------|
| 1 | Place Value | Discover, explore, practice and play with hundreds / tens / ones |
| 2 | Build the Number | Learns, explores and plays by composing numbers from place-value counters |
| 3 | What's My Number? | Learn → Explore → Apply → Game with place-value clues |
| 4 | Place Value Challenge | 9 fixed questions; only first-try answers score |
| 5 | Add Numbers | 100-question runs with leveled addition decks |
| 6 | Regrouping Fun | Step-by-step carry animation with 10 fixed puzzles |
| 7 | Number Race | Timed gate race with easy / medium / hard decks |
| 8 | Falling Numbers | Catch / solve / beat rounds with a deterministic lesson plan |

Around the games, NUMORA also provides:

- Splash, welcome, register and login flows, with offline accounts (salted SHA-256 secret-code hashing)
- Rewards, achievements, progress and profile screens
- Settings (music, sound effects, voice/TTS, language)
- A teacher / admin area: login, dashboard, per-student views
- A background sync queue (20 s daemon) that flushes progress to the backend when online
- In-app music and sound effects, text-to-speech prompts, share support

## Tech stack

- **Flutter** with Material widgets and a custom theme (`lib/theme/numora_theme.dart`)
- **provider** for app state, **shared_preferences** for local persistence
- **http** + **crypto** for backend sync and hashing, **audioplayers**, **flutter_tts**, **share_plus**
- Font: Baloo 2 (bundled in `assets/fonts/`)

## Getting started

### Prerequisites

- Flutter SDK (stable channel) with Dart `^3.14.0`
- Android toolchain (for APKs) and/or Chrome (for web)

### Run

```bash
flutter pub get
flutter run            # pick a connected device
flutter run -d chrome  # or run in the browser
```

### Build

```bash
flutter build apk      # Android
flutter build web      # Web
```

### Configuration

The app works fully offline. To sync with a NUMORA backend, open the teacher/admin login from the app and enter the server address there (stored locally as `api_url`).

## Testing

```bash
flutter analyze
flutter test
```

The suite under `test/` covers unit tests (game engines, scoring, progress, storage, sync, auth) and widget tests (screen flows, layouts, persistence, teacher offline mode, goldens).

## Project structure

```
lib/
  main.dart, app.dart        App entry, root navigator, sync daemon
  core/                     API, storage, sync, accounts, auth, music, voice, diagnostics
  games/                    Game engines (addition, race, regrouping, place value, question pools)
  navigation/               Route table
  screens/                  All screens (games, sessions, teacher area, settings, auth)
  state/                    AppState (ChangeNotifier)
  theme/                    NUMORA theme
  widgets/                  Shared widgets (HUD, mascot, modals, animations)
assets/
  fonts/                    Baloo 2 font family
  images/                   App icon, splash and Android adaptive icon layers
  music/                    Background music loops
  sfx/                      Sound effects
test/                       Unit and widget tests
docs/                       Migration notes, RN → Flutter comparison and UI screenshots (docs/screenshots/)
web/                        Web runner
android/                    Android runner
```

### Assets

- `assets/images/icon.png` – app icon
- `assets/images/splash-icon.png` – splash artwork
- `assets/images/android-icon-{background,foreground,monochrome}.png` – adaptive icon layers
- `assets/music/*.wav` – one loop per activity
- `assets/sfx/*.wav` – UI and game feedback sounds

New assets should be added under `assets/` and declared in `pubspec.yaml`.

## Repository notes

These are intentionally **not** committed (see `.gitignore`):

- `students.db` – local SQLite database with student records
- `apk_backup/` – APK artifacts
- `web_evidence/` – development screenshots
- `build/`, `.dart_tool/`, `.idea/` – generated or machine-specific files

## License

No license has been specified for this project yet. Add a `LICENSE` file before distributing it.
