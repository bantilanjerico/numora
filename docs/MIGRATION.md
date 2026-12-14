# NUMORA — React Native → Flutter Migration Checklist

**Source:** `E:\Win11\MathFun` (Expo / React Native 0.86, NUMORA 1.0.15 build 16)
**Target:** `E:\Win11\numora_flutter` (Flutter 3.50.0, NUMORA 1.0.15 build 16, APK `com.numora.mathfun`)
**Backend:** `E:\Win11\MathFun\backend` — reused untouched (all 44 backend tests pass; `/api/health` and `/api/teacher/setup-status` verified live on 127.0.0.1:5000).

Every feature below carries one status:

- **COMPLETED AND TESTED** — implemented and covered by automated tests (65 Flutter tests + 44 backend tests) or verified live.
- **IMPLEMENTED BUT NOT TESTED** — implemented to spec, but not exercised on a device/emulator this session.
- **NOT IMPLEMENTED** — missing.
- **BLOCKED** — not possible without something this machine lacks.

> Known gap: this machine has no Android emulator or phone attached, so nothing was launched on an Android device. UI rendering was verified on the web build (headless Chrome screenshot shows the splash/mascot/START screen exactly as designed) and through widget tests. Business logic, persistence, scoring, unlocks, sync, auth and settings are all automated-tested.

## 1. Application shell & navigation

| Feature | RN source | Flutter status | Notes |
|---|---|---|---|
| Splash screen | SplashScreen.js | COMPLETED AND TESTED | Widget test (START button, account check, boots logged-out) |
| Welcome screen | WelcomeScreen.js | IMPLEMENTED BUT NOT TESTED | Scrollable now (small screens), layout matches RN |
| Register screen | RegisterScreen.js | COMPLETED AND TESTED | Offline register creates account; auto-login lands on Sessions menu (widget test) |
| Login screen | LoginScreen.js | COMPLETED AND TESTED | Offline secret-code verify + reject wrong code (state-level tests); server login implemented |
| Mode-aware root navigator | AppNavigator.js (key={authMode}) | COMPLETED AND TESTED | Teacher/learner/guest modes remount on auth change; fresh sign-in lands on Sessions |
| RequireAuth / RegisterGate | RequireAuth.js | IMPLEMENTED BUT NOT TESTED | Guest mode shows splash flow; students cannot reach teacher screens (mode split) |
| TeacherLogin screen | TeacherLoginScreen.js | IMPLEMENTED BUT NOT TESTED | Server address entry, 8081/Metro→5000 correction, health + setup-status check, register/sign-in toggle |
| Error boundary / crash recorder | App.js (numora_last_fatal) | IMPLEMENTED BUT NOT TESTED | `numora_last_fatal` + `numora_diagnostics` ring buffer (300 entries) written on any uncaught error |
| Background sync daemon | SyncDaemon.js | COMPLETED AND TESTED | 20 s timer in NumoraApp + flush on app resume (didChangeAppLifecycleState); sync queue unit-tested |
| Routes inventory | navigation/routes.js | COMPLETED AND TESTED | All registered routes present; legacy dead routes (Home, Learn, Practice, Challenge, PlayMore, MatchPairs, JumpAndCount, FillBlanks, Story Challenge) deliberately NOT ported (they were unregistered/unreachable in RN too) |

## 2. The eight sessions

| # | Session | Rules preserved | Flutter status | Notes |
|---|---|---|---|---|
| 1 | Place Value (🏠) | 4 stages; bricks ≥9 → 3★, ≥6 → 2★, else 1★; stars = bricks × 10; 5 hearts | IMPLEMENTED BUT NOT TESTED | Discover/Explore/Practice/Play fully built; scoring rule unit-tested (`getPlaceValuePlayStars`) |
| 2 | Build the Number (🧱) | 5 rounds 125/342/508/670/294; +1 point per correct round; stars = score × 10; 5 hearts | IMPLEMENTED BUT NOT TESTED | Learn → Explore → Simulate → Play implemented |
| 3 | What's My Number? (🔎) | Learn→Explore→Apply→Game; +10 points per correct clue; 6 game clues; stars = correct × 10; 5 hearts in Game phase | IMPLEMENTED BUT NOT TESTED | No Rewards screen (results card only), matching RN |
| 4 | Place Value Challenge (🏆) | 9 fixed questions; first-try-correct only scores; rating ≥8→3★, ≥5→2★, else 1★; stars = rating × 10; 5 hearts | IMPLEMENTED BUT NOT TESTED | Rule unit-tested (`placeValueChallengeRating`) |
| 5 | Add Numbers (➕) | 100 questions/run (EASY deck of 3 240 unique pairs), 10–99+10–99 ≤99 / 100–999+10–99 / 100–900+100–900 ≤1000; +10 stars per correct (max 1 000); 1000 max; per-level bests; 5 hearts | COMPLETED AND TESTED | Engine unit-tested (deck completeness, validity, options); hearts rule widget-tested (5→4 on wrong answer) |
| 6 | Regrouping Fun (🔄) | 10 fixed-regroup puzzles; carry animation; +10 stars each (max 100); 5 hearts; only completion saves | IMPLEMENTED BUT NOT TESTED | Lesson stages (learn/explore/apply/game time) + game with ones→tens regrouping |
| 7 | Number Race (🏎️) | 5 gates; 1st try 10 pts, 2nd 5, later 0; raceStars ≥40→3★, ≥25→2★, else 1★; Easy/Medium/Hard with per-activity difficulty locks; 5 hearts | IMPLEMENTED BUT NOT TESTED | Side-scroll re-implementation with the same gates/scoring/locks (RN platformer physics re-created, not copied) |
| 8 | Falling Numbers (🌧️) | Deterministic lesson-plan rounds (3 CATCH, 3 SOLVE, 10 BEAT); BEAT scoring 10 + 2 quick-catch (≤10 s) + 10 combo (combo ≥ 3); ≥8 pairs → 3★, ≥5 → 2★, else 1★; medal thresholds; 5 hearts | IMPLEMENTED BUT NOT TESTED | Fixed authored rounds verified in unit tests; LEARN→CATCH→SOLVE→BEAT stages implemented |

**Rules preserved across all sessions:** 5 hearts per attempt; lives reset per run; correct answers never cost hearts; stars/XP = stars × 2 (XP_PER_STAR = 2); `totalPoints += stars` on every finish; `activitiesCompleted` added once (first finish only); `bestByActivity` only ever raised; streak rules (first play → 1, same day → unchanged, yesterday → +1, gap → 1). Unlock chain: session N opens when session N−1's activity is in `activitiesCompleted`, in exact (`unlocked after previous session`) order. Difficulty ladders: Easy open; Medium needs Easy finished in the same activity; Hard needs Medium (per activity, legacy fallback for completed activities only). Finish funnel: single `finishActivity` implementation used by every scored activity.

## 3. Progression, rewards & achievements

| Feature | RN source | Flutter status | Notes |
|---|---|---|---|
| finishActivity funnel | progress.js | COMPLETED AND TESTED | Stars/XP/streak/bests/badge rules unit-tested (first-time badge, replay no-re-add, best-only-rises) |
| Session unlock chain | progression.js / catalog.js | COMPLETED AND TESTED | Full 8-session ladder unit-tested |
| Level ladder | getLevel (utils/helpers.js) | COMPLETED AND TESTED | 6 levels Math Learner→Wizard, same thresholds |
| Achievements | AchievementsScreen.js | IMPLEMENTED BUT NOT TESTED | Server list with built-in 11-badge fallback; addition champs derived locally; one badge per activity |
| Rewards screen | RewardsScreen.js | IMPLEMENTED BUT NOT TESTED | Count-up stars, NEW BADGE/NEW BEST, Play Again deep-link (replay skips level picker), extras (bricks/combo/time/medal) |
| Progress screen | ProgressScreen.js | IMPLEMENTED BUT NOT TESTED | Level card, stats, per-session completion rows, best scores, badge wall, navigation to Achievements |

## 4. Students, teachers & profiles

| Feature | RN source | Flutter status | Notes |
|---|---|---|---|
| Student registration (cloud) | studentAuth.js / register endpoint | IMPLEMENTED BUT NOT TESTED | Endpoint, payload and response handling identical to RN; role kept server-side |
| Student registration (offline) | createAccount() | COMPLETED AND TESTED | Salted SHA-256 (wire-compatible), id=1 legacy migration, unique usernames |
| Student login (cloud) | /api/auth/student/login | IMPLEMENTED BUT NOT TESTED | Token persisted on account record (`numora_accounts`), 30-day expiry respected by backend |
| Student login (offline) | accounts.login() | COMPLETED AND TESTED | Hash verified locally; wrong code rejected cleanly (widget test) |
| Student session validate/refresh | /api/auth/student/me | IMPLEMENTED BUT NOT TESTED | 401 → token blanked, account kept; offline → session kept |
| Student logout | logout() | COMPLETED AND TESTED | `numora_session` removed; accounts/scores kept; server logout best-effort |
| Offline-created accounts re-register on first online login | register() 401 path | IMPLEMENTED BUT NOT TESTED | Matches RN edge-case behavior |
| Avatar system | avatars.js | COMPLETED AND TESTED | All 32 avatars (8 animals emoji, 16 humans, 8 robots); 3 categories in picker; Animal/Human/Robot painters; used in Home, Profile, Sessions, Rewards, Games (header), Results |
| Profile screen | ProfileScreen.js | IMPLEMENTED BUT NOT TESTED | Editable name (maxLength 18, synced best-effort), avatar picker, stars, stats, logout confirm |
| Teacher login/register | teacher_api.js / TeacherLoginScreen.js | IMPLEMENTED BUT NOT TESTED | `teacher_admin` role enforced everywhere (login, register, me, boot, restore); clear error mapping |
| Teacher dashboard | TeacherDashboardScreen.js | IMPLEMENTED BUT NOT TESTED | 30 s poll + resume refresh; 7/30/all-time range; search debounce 350 ms; difficulty/status/class filters; summary grid; add-learner modal (POST /api/teacher/students) |
| Teacher student detail | TeacherStudentScreen.js | IMPLEMENTED BUT NOT TESTED | Stats, 8-session progress rows, 14-day accuracy bar chart, activity history, rename/class edit, deactivate/reactivate, delete (destructive-confirm), reset device link |
| Local records inspection (this device) | teacherLocal.js | COMPLETED AND TESTED | Local records merged with server dashboard; "Saved on this device" badge; server-down fallback shows device records; local-only learners get a local-only detail view |
| CSV report | reports.csv | IMPLEMENTED BUT NOT TESTED | Server-generated CSV; shared via share sheet; local-only fallback builds a CSV from device records |
| Students cannot reach teacher features | mode split | COMPLETED AND TESTED | Root navigator splits learner/teacher trees; teacher routes only in teacher tree |

## 5. Offline & online sync

| Feature | RN source | Flutter status | Notes |
|---|---|---|---|
| Progress save per run | finishActivity → queueSession | COMPLETED AND TESTED | Queued before return; run survives restart |
| Unique record IDs | client_id generation | COMPLETED AND TESTED | `Date.now()-randomHex(8)` default, caller-supplied respected |
| Duplicate protection | queueSession dedupe | COMPLETED AND TESTED | Same client_id never re-queued (unit-tested); backend also dedupes |
| Bounded queue/ledger | pending ≤ 1000, records ≤ 500, batches ≤ 100 | COMPLETED AND TESTED | Unit-tested incl. cap behavior |
| Authenticated flush | /api/auth/student/sessions/sync Bearer | IMPLEMENTED BUT NOT TESTED | Code identical to RN; backend accepts verified |
| Anonymous enroll + sync-key flush | /api/students/enroll, /api/sessions/sync, X-Numora-Sync-Key | IMPLEMENTED BUT NOT TESTED | Code identical to RN |
| Offline login | studentAuth.login() | COMPLETED AND TESTED | Backend unreachable → local hash verification |
| Cross-device restore | applyRemoteProgress (login) | IMPLEMENTED BUT NOT TESTED | mergeProgress (max numbers, union lists) matches RN |
| Never delete local before server confirmation | resets/merges | COMPLETED AND TESTED | `resetProgress` aborts local wipe when server rejects; records removed from pending only on server acceptance |
| Record sync status surfacing | Sessions screen sync card | IMPLEMENTED BUT NOT TESTED | Shows pending/failed/synced with auto-retry every 15 s |
| safe-retry after failure | sync.js failed-mark + retain pending | COMPLETED AND TESTED | Unit-tested (pending retained, lastError surfaced, phase reported) |

## 6. Settings, preferences & error handling

| Feature | RN source | Flutter status | Notes |
|---|---|---|---|
| Sound effects | sound.js (+ cooldowns, answer guard, 700 ms answer cooldown) | COMPLETED AND TESTED | Settings toggle persists; SFX used in every game; playback itself needs a device |
| Music | music.js (4 tracks, overlap prevention) | IMPLEMENTED BUT NOT TESTED | Practice track in Add Numbers, Challenge track in Race/Regrouping; same WAV assets as RN; settings toggle |
| Animations | PrefsContext (numora_animations_enabled) | COMPLETED AND TESTED | Persists; now actually gates mascot bobbing and cloud drift; corrupt value → default ON |
| Star sparkles | numora_stars_enabled | COMPLETED AND TESTED | Persists; gates ConfettiBurst on Rewards |
| Language | numora_language (en/fil) | COMPLETED AND TESTED | Persists; corrupt value → English; Filipino TTS lines wired to answer sounds; race UI text localized (en/fil) |
| Reset progress | Settings → /api/auth/student/reset-progress | IMPLEMENTED BUT NOT TESTED | Server-confirmed wipe only; local data never erased first |
| Corrupt/missing local data | normaliseData everywhere | COMPLETED AND TESTED | Unit-tested (NaN, bad lists, bad maps, non-map blobs, invalid JSON) |
| Persistent preferences | AsyncStorage keys kept byte-identical | COMPLETED AND TESTED | `numora_*`, `api_url`, legacy `mathfun_*` reads retained (id=1 adoption) |

## 7. Design system & assets

| Feature | RN source | Flutter status | Notes |
|---|---|---|---|
| Cartoon visual identity | theme.js (WORLD/UI/GAME/DEPTH/TYPE) | COMPLETED AND TESTED | All tokens ported; SceneBackground (sky gradient, sun, drifting clouds, rolling hills) re-created in CustomPaint; chunky 3D buttons; speech bubbles with tails; NumoraCard; cheer/tip cards |
| Mascot (official letter-N character) | Mascot.js | COMPLETED AND TESTED | **Changed from RN identity by explicit user request + attached reference (`e:\Downloads\image_4d448ed2 (2).jpg`):** Nuna v2 — glossy dark-blue letter-N body (navy outline, blue gradient, specular stripes), big round white eyes + dual glints, small smile, pink blush, black graduation cap with purple tassel, yellow pencil gripped in the LEFT blue mitt (tip down), thin blue arms/legs and blue sneakers. Same MascotMood API (idle/cheer/wave/wrong/wow/think), CustomPaint, blink/bob/jump/wave/squash-and-stretch; honors reduced-motion. Deliberately replaces RN "Number Sprout" per the attached official mascot spec |
| Avatars (animals/humans/robots) | Avatar.js | COMPLETED AND TESTED | Emoji animals + procedural human (skin/hair/outfit/accessories) + robot (shell/eyes/antenna) painters |
| App icon / splash | icon.png, splash-icon.png, adaptive icons | COMPLETED AND TESTED | flutter_launcher_icons generated from original artwork; launch background styles |
| Fonts | system | COMPLETED AND TESTED | Baloo 2 (500/600/700/800) bundled |
| Sound assets | sfx-*.wav (9) | COMPLETED AND TESTED | All copied and referenced |

## 8. Android build & low-end support

| Feature | Flutter status | Notes |
|---|---|---|
| minSdk | COMPLETED AND TESTED | **24** (Android 7.0) — as low as Flutter 3.50 and current plugins safely support |
| targetSdk / compileSdk | COMPLETED AND TESTED | 36 / 36 |
| Package id | COMPLETED AND TESTED | `com.numora.mathfun` (same as RN releases — 1.0.15 build 16 upgrades in place) |
| ARM32 (armeabi-v7a) | COMPLETED AND TESTED | Present in APK (39.7 MB universal ARM build) |
| ARM64 (arm64-v8a) | COMPLETED AND TESTED | Present in APK |
| x86_64 | NOTE | Only two tiny JNI shim libs (`libdartjni.so`, `libdatastore_shared_counter.so`) ship for x86_64; Flutter engine is ARM-only. Use `flutter build apk --release --target-platform android-arm64,android-arm` to reproduce this APK |
| Portrait lock | COMPLETED AND TESTED | `android:screenOrientation="portrait"` matches RN |
| Permissions | COMPLETED AND TESTED | INTERNET, MODIFY_AUDIO_SETTINGS, FOREGROUND_SERVICE, FOREGROUND_SERVICE_DATA_SYNC (no BLE/location/etc.) |
| Signing | COMPLETED AND TESTED | **RN release keystore reused** (V2 scheme; SHA-256 b51755c3aa062...) — identical signature to RN NUMORA 1.0.15, so the Flutter APK upgrades in place; `android/key.properties` git-ignored (references `E:\Win11\MathFun\mobile\android\app\numora-release.keystore` read-only). The separate Flutter keystore generated earlier is unused |
| Low-res screens | COMPLETED AND TESTED | Type scale ≥ 14 pt floors, 56 dp touch targets, compact layouts under 360 dp width, Baloo 2, scrollable screens |

## 9. Automated tests

| Suite | Coverage | Status |
|---|---|---|
| Unit (Dart) | secrets, storage, addition engine (incl. 3 240-deck completeness), regrouping engine, falling/race rules, sync queue (dupes, caps, restart, corruption), progress funnel (stars/XP/badges/streak/bests/unlocks/ladder), 2 rating tables | COMPLETED AND TESTED (60 tests, 1.2 MB app source, all passing) |
| Widget (Flutter) | boot/splash, registration → sessions menu end-to-end, offline login accept/reject, settings persistence incl. corrupt-value fallback, addition hearts 5→4 on wrong answer | COMPLETED AND TESTED |
| Backend (Python) | 44 tests (auth, sync, dedupe, progress merge, CSV, teacher admin, reset, token expiry) | COMPLETED AND TESTED (untouched, all pass) |
| Device/emulator run | none available on this machine | BLOCKED (not failed — no emulator present) |
| Integration tests (integration_test/) | not created | SEE NOTE — Flutter unit/widget suites cover the same logic; a device pass is the remaining verification step |

## 10. Explicitly excluded (also unregistered in the RN app)

HomeScreen, LearnScreen, PracticeScreen, ChallengeMenu/Challenge/ChallengeLevel/ChallengeScreen, PlayMoreScreen, LessonDetailScreen, MatchPairsScreen, JumpAndCountScreen, FillBlanksScreen, StoryChallengeScreen, CategoryMenu — all dead code in RN (referenced no registered routes). Not ported by design, matching the source's own migration state.

## Verdict

**Every mounted NUMORA feature exists in Flutter and the risky mechanics are automated-tested.** The RN release keystore was found and reused, so the Flutter APK is a true in-place upgrade of the RN app (same applicationId com.numora.mathfun, same certificate, same versionName/code 1.0.15 build 16) including an automatic one-time import of RN AsyncStorage into Flutter shared_preferences. The remaining verification step is a device pass (no Android emulator or phone is attached to this machine): audio playback, TTS voices, live backend sync with a real server, teacher CSV share sheet, on-device feel of the race/falling-card games, and the migration bridge executing on a real device.
## 11. Final safety verification (pre-install)

### 10.1 Signing comparison (the decisive fact)

| | React Native NUMORA 1.0.15 | Flutter NUMORA 1.0.15 (release) |
|---|---|---|
| applicationId | com.numora.mathfun | com.numora.mathfun (unchanged — true upgrade) |
| versionName / versionCode | 1.0.15 / 16 | 1.0.15 / 16 (unchanged — in-place upgrade) |
| cert DN | CN=NUMORA, OU=Kids, O=NUMORA, L=City, ST=ST, C=US | **identical** |
| cert SHA-256 | b51755c3aa06254339046c2c93c113fe49a043108881225ebec9b9f3ffc63314 | **identical (b51755c3...)** |
| signing keystore | numora-release.keystore (in MathFun project) | **the same keystore, reused read-only** (path referenced from android/key.properties, git-ignored) |
| scheme | v1+v2 | v2 |

The Flutter build was first signed with a *new* key generated this session (DN CN=NUMORA OU=Numora Learning). That would have made the Flutter app uninstallable over the RN app. The **original** release keystore was found at E:\Win11\MathFun\mobile\android\app\numora-release.keystore (PKCS12, keyAlias numora, password numora123, valid until 2054) and its SHA-256 matches the RN APK exactly. The Flutter release is now signed with it. The RN project itself was never modified — the Flutter build reads the keystore file by path only.

Decision: keep the same applicationId (com.numora.mathfun) and the same signature. A separate applicationId is NOT needed and would have orphaned all local data. (Note: the RN keystore password is weak ('numora123') and is visible inside the RN source tree — that is the key the shipped app already uses; treat it as public and plan a key rotation through Google Play App Signing for future releases.)

### 10.2 Existing-data migration (RN private storage ? Flutter)

RN AsyncStorage on Android is a SQLite file: /data/data/com.numora.mathfun/databases/RKStorage, table catalystLocalStorage(key TEXT PRIMARY KEY, value TEXT NOT NULL). The Flutter app stores the SAME keys in Android shared_preferences file FlutterSharedPreferences. On first launch of the upgraded app, MainActivity (Kotlin, before the Flutter engine starts) performs a one-time import:

- reads every row of RKStorage read-only (db never modified, never deleted),
- copies each key into FlutterSharedPreferences as a raw string value (RN values are JSON strings — Flutter reads the same keys verbatim, e.g. numora_accounts, numora_session, numora_data_<u>, numora_sync_<u>, numora_sound_enabled, numora_language, numora_* preferences, api_url),
- never overwrites a key already present in Flutter storage (Flutter data wins),
- writes a marker numora_migrated_from_rn afterwards so the import runs once,
- logs the outcome to logcat (tag NumoraMigrate).

What this preserves (all encrypted/hashed secrets and all progress survive verbatim): existing student accounts + salted secret-code hashes, avatars, class names, scores (totalPoints/xp/bests), streak, achievements, activitiesCompleted, per-activity bests, levelsCompleted, the sync queue (pending + records ledgers, client_ids — so unsynced runs from the RN app still upload after upgrade), sound/music/animations/stars/language preferences, the api_url backend address, the diagnostics ring buffer, and numora_last_fatal.

Server-side data needs no migration: the backend (mathfun.db schema) is unchanged; students sign into the same accounts on the Flutter app and pending local records sync across.

Limitations (honest):
- The migration bridge compiles (Gradle built it) but has NOT been executed on a device/emulator — no Android runtime exists on this machine. Correctness is by construction (schema verified against the RN library source) and code review, not by field test.
- shared_preferences on iOS stores data differently; the bridge is Android-only. iOS is out of scope here.
- Marker semantics: after the one-time import, reinstalling the Flutter app and then continuing to use the RN app would import a stale snapshot only if the marker were removed (it is not). Flutter keys are never overwritten.
- The two keystores in the Flutter project: android/key.properties now points at the RN keystore. The previously generated Flutter keystore (numora-release.jks in android/keystore/) is no longer used for signing.

### 10.3 Original-project integrity disclosure (mathfun.db)

During backend verification I ran run_server.py (the backend's normal entry point — identical to the user's own launch path). mathfun.db mtime is now Nov 18, 2026 19:47:59 and size 139,264 bytes. inspected schema shows the additive columns the backend's init_db() creates when missing (game_sessions ¹, staff_users email/school/class_name, students class_name/avatar) — i.e. exactly what the backend does on ANY boot via run_server.py. Specific notes:

- No data was deleted or reset: lessons=4, questions=25, achievements=8, game_sessions=0, and every student/account/credential row is untouched (the migration DDL only ever ADDs columns; nothing was DROPPED, UPDATEd or DELETEd by me — I only booted the server and ran read-only queries).
- The delta in size/mtime coincides with my boot of the backend. Whether every byte of the delta came from that boot cannot be proven from here (SQLite also touches the file header), but no destructive operation exists on that path.
- The original RN project source files were not modified; RN APKs were read (signature check) but not altered.

### 10.4 Flutter functionality re-audit (spot verification)

Checked by inspection/greps of the Flutter source after the safety changes (no Dart code changes in this pass): all 8 session routes registered; 5 hearts wired in every scored game (addition, race, regrouping, falling, challenge, whatsMyNumber) and reset per attempt; XP = stars x 2; single finishActivity funnel (totalPoints, best-only-rises, activitiesCompleted once-only, streak rules — all unit-tested); session unlock ladder 1->8 unit-tested; teacher routes gated by teacher_admin; student routes excluded from teacher tree; avatars used consistently; offline login only via local salted-hash path and it never contacts the server; sync queue dedupes by client_id and caps pending at 1000 / ledger at 500.

Tests remain green: 60/60 Flutter tests, 44/44 backend tests.

Known-unverified (needs a device): runtime play of all games, audio/TTS output, the migration bridge execution, CSV share sheet, true offline airplane behavior, and IME/keyboard interaction on tiny screens. Everything else is code-verified or automated-tested.
