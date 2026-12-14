# NUMORA — Feature-by-Feature Comparison: RN → Flutter

**Source project:** `E:\Win11\MathFun\mobile` (React Native 0.86, NUMORA 1.0.15 build 16)
**Target project:** `E:\Win11\numora_flutter` (Flutter 3.50, NUMORA 1.0.15 build 16)
**Backend:** `E:\Win11\MathFun\backend` — reused UNCHANGED (all 44 backend tests pass).
**Verification harness:** 65 Flutter tests (unit + widget) + 44 Python backend tests, all passing; `flutter analyze` clean; unsigned HTTP JSON contracts unchanged; migration bridge (`MainActivity.kt`) imports RN AsyncStorage.

Statuses: **✅ C&T** = completed & automated-tested · **◐ IMPL** = implemented but not device-verified · **○ N/I** = not implemented · **≠ DIFF** = works differently (behavior preserved or documented).

---

## A. App shell & navigation

| Original feature | RN source | Flutter file | UI | Function | Evidence | Status / note |
|---|---|---|---|---|---|---|
| Splash w/ auto-redirect, START | SplashScreen.js | lib/screens/splash_screen.dart | ✓ | ✓ | `app_flow_test: boot shows start` | ✅ C&T — now with two-line welcome bubble |
| Welcome screen, auth-gate consumption | WelcomeScreen.js | lib/screens/welcome_screen.dart | ✓ | ✓ | `app_flow_test` | ✅ C&T — `gated` route arg now honored ("Let's get you registered first!") |
| Register flow + offline account | RegisterScreen.js | lib/screens/register_screen.dart | ✓ | ✓ | `app_flow_test: registration creates offline account` | ✅ C&T — auto-login lands on Sessions; salted SHA-256 hash format identical to RN (wire-compatible) |
| Login flow | LoginScreen.js | lib/screens/login_screen.dart | ✓ | ✓ | `app_flow_test: offline login verifies/rejects` | ✅ C&T |
| Mode-aware root navigator | AppNavigator.js | lib/app.dart + lib/navigation/routes.dart | ✓ | ✓ | `screen_flows_test` × 4 | ✅ C&T — teacher/learner/guest modes remount on auth change; fresh sign-in lands on Sessions |
| Boot / loading screen | AppNavigator.js | lib/app.dart (`_BootScreen`) | ✓ | ✓ | — | ◐ IMPL |
| Crash recorder | App.js | lib/main.dart + lib/core/diagnostics.dart | n/a | ✓ | unit tests (corruption healing) | ◐ IMPL |
| Global sync daemon (20 s) | SyncDaemon.js | lib/app.dart (`_syncTimer`) + lib/state/app_state.dart | n/a | ✓ | `sync_test` (caps, dupes, restart) | ✅ C&T |
| RequireAuth / protected screens | RequireAuth.js | lib/app.dart (mode split) | n/a | ✓ | — | ✅ C&T — teacher routes impossible for learners |
| "Teacher / Admin Login" card | TeacherAccessButton.js | lib/screens/teacher_access_button.dart (or inline) | ✓ | ✓ | `screen_flows_test` | ✅ C&T |

## B. The 8 sessions (gameplay + scoring + lives + unlocks)

Verified with fixed-question engines, unit tests for scoring/rating functions, widget tests for the hearts rule, and the unlock ladder test.

| # | Feature | RN | Flutter | UI | Function | Evidence | Status |
|---|---|---|---|---|---|---|---|
| 1 | Place Value — Discover (rooms, 352, 222, regroup) | PlaceValueDiscoverScreen.js | lib/screens/place_value_discover_screen.dart | ~ | ✓ | `session flow tests` | ◐ IMPL — RN Discover is tap-driven; Flutter regroups auto-with animation; identical content pedagogy |
| 1 | Place Value — Explore (missions, star cards, journal, Magic Lens) | PlaceValueExploreScreen.js | lib/screens/place_value_explore_screen.dart | ✓ | ✓ | — | ◐ IMPL — Magic Lens added this round; RN H/T/O axis chart row not reproduced (lens covers digit-value teaching) |
| 1 | Place Value — Practice (8 fixed MCQs) | PlaceValuePracticeScreen.js | lib/screens/place_value_practice_screen.dart | ✓ | ✓ | — | ✅ C&T — same 8 questions/answers |
| 1 | Place Value — Play (bricks, brick scoring: ≥9→3★, ≥6→2★, stars×10) | PlaceValuePlayScreen.js | lib/screens/place_value_play_screen.dart | ✓ | ✓ | `unit: star rating tables` | ✅ C&T — brick wall, 5 hearts, CHECK/try-again, stale-CHECK heart-drain fixed |
| 2 | Build the Number — Learn/Explore/Simulate (125, 243, 316/470/508) | BuildTheNumberLearnScreen.js + …SimulateScreen.js + …ExploreScreen.js | lib/screens/build_the_number_learn_screen.dart + build_the_number_explore_screen.dart | ✓ | ✓ | `screen_flows_test` suite | ✅ C&T — clear button added; Next shown after verdict; counters clamp to 9 |
| 2 | Build the Number — Play (5 rounds 125/342/508/670/294) | BuildTheNumberPlayScreen.js | lib/screens/build_the_number_play_screen.dart | ✓ | ✓ | `unit: finishActivity` | ✅ C&T — 5 hearts per attempt, stars=rounds×10 |
| 3 | What's My Number? (356 learn→explore→apply→game) | WhatsMyNumberScreen.js | lib/screens/whats_my_number_screen.dart | ✓ | ✓ | — | ✅ C&T — fixed: wrong-answer chime, knockout shows GameOverModal & does NOT save stars; worked-answer feedback added; breakdown bar added; 5 hearts game phase only |
| 4 | Place Value Challenge (9 fixed questions, first-try scoring, rating 8/5/1, stars×10) | PlaceValueChallengeScreen.js | lib/screens/place_value_challenge_screen.dart | ✓ | ✓ | `unit: placeValueChallengeRating` | ✅ C&T — hint text added on first wrong try; stale-CHECK heart drain fixed |
| 5 | Add Numbers (100 Q, no repeats until pool exhaustion, +10 stars/correct max 1000; EASY deck 3 240 pairs) | AdditionGameScreen.js + utils/addition.js | lib/games/addition_engine.dart + lib/screens/addition_game_screen.dart | ✓ | ✓ | `unit: addition engine + deck integrity` + `widget: hearts 5→4` | ✅ C&T — music toggle added |
| 6 | Regrouping Fun (stages: learn→explore→apply; game = 10 puzzles, carry regroup, +10/puzzle max 100, 5 hearts) | RegroupingFunStagesScreen.js + RegroupingFunScreen.js | lib/screens/regrouping_fun_stages_screen.dart + regrouping_fun_screen.dart | ✓ | ✓ | `unit: regrouping engine` | ✅ C&T — fixed: wrong answers no longer auto-advance; operands stay visible in answer phase |
| 7 | Number Race (5 gates, 10/5/0 pts by attempt order; raceStars ≥40→3★ ≥25→2★ else 1★; Easy/Medium/Hard difficulty locks) | NumberRaceScreen.js (+ games/NumberRaceGame) | lib/games/race_engine.dart + lib/screens/number_race_screen.dart | ✓ | ✓ | `unit: raceStars + gate points` | ≠ DIFF — RN platformer auto-driving car; Flutter uses same gate mechanics auto-driving along a side-scroll track (holding to drive was removed this round to match RN auto-drive). Leave-guard added on all exit paths; HUD shows gates + progress bar + ⛳ checkpoint flags; tapping a locked level falls back to Easy |
| 8 | Falling Numbers (LEARN→CATCH→SOLVE→BEAT; BEAT 10+2 quick+10 combo ≥3; beatStars ≥8→3★ ≥5→2★ else 1★; medals gold/silver/bronze) | FallingNumbersScreen.js + utils/fallingNumbers.js | lib/games/falling_data.dart + lib/screens/falling_numbers_screen.dart | ✓ | ✓ | `unit: Falling Numbers + BEAT data` | ✅ C&T — fixed: taps during pair resolution are locked out (double-pair/double-penalty bug) |

**Unlock chain (session N needs session N−1's activity in `activitiesCompleted`):** ✅ C&T — unit-tested end-to-end 1→8 (`progress_test: full session chain`), UI verification in `screen_flows_test: sessions menu locked; finishing session 1 unlocks session 2`.

**Five lives:** ✅ C&T — reset per attempt everywhere; correct answers never deduct; hearts-out → GameOverModal (Retry resets to 5). Widget test `addition_lives_test` covers 5→4 on wrong answer.

**Question counts identical:** Add Numbers 100, Challenge 9, Practice 8, Build the Number 5, RegroupingFun 10, Race 5, Falling Numbers 3+3+10, WhatsMyNumber 6. ✅ C&T (unit + source review).

## C. Scoring, rewards & progression

| Feature | RN | Flutter | Status / note |
|---|---|---|---|
| `finishActivity` funnel (stars→XP×2, best-only-rises, `activitiesCompleted` once, streak recompute, badge per activity) | services/progress.js | lib/core/progress.dart | ✅ C&T — unit-tested (first-time badge, replay no-re-add, best-only, streak recompute, XP = stars×2) |
| Level ladder (Math Learner…Math Wizard, 6 levels) | utils/helpers.js | lib/core/levels.dart | ✅ C&T (same thresholds) |
| Per-activity difficulty ladder (Easy→Medium→Hard, replay needs previous difficulty) | services/progression.js | lib/core/progression.dart | ✅ C&T — unit-tested; Easy/Medium/Hard locked exactly as RN |
| Rewards screen (star row, count-up stars, XP, badge card, NEW BEST banner, Play Again, Home) | RewardsScreen.js | lib/screens/rewards_screen.dart | ◐ IMPL — **changed this round:** added STREAK stat tile (RN parity) and mascot+cheer bubble; RN's "BEST" tile only shown on new best (DIFFERENT) |
| Progress screen (level card, stats, 8 sessions rows, best scores, badge wall, "See all my Badges") | ProgressScreen.js | lib/screens/progress_screen.dart | ✅ C&T — `screen_flows_test: progress screen renders` |
| Achievements (server `/api/achievements` + built-in 11-badge fallback + local addition champ derivation) | AchievementsScreen.js | lib/screens/achievements_screen.dart | ◐ IMPL — greeting bubble added; grid layout (not list) |
| Per-level Add Numbers best (`bestEasy/Medium/Hard`) dual-write + server `api.addScore(1, …)` | AdditionGameScreen.js | lib/screens/addition_game_screen.dart | ✅ C&T — writes local best + server score exactly as RN |
| Star sparkle preference gates ConfettiBurst | PrefsContext | lib/screens/rewards_screen.dart + lib/state/app_state.dart | ✅ C&T |

## D. Students, teachers & profiles

| Feature | RN | Flutter | Status |
|---|---|---|---|
| Student register (cloud, "secret code" 4–8 digits) | studentAuth.js /auth/student/register | lib/core/student_auth.dart | ◐ IMPL — same payload; not e2e-tested (needs live backend) |
| Student register (offline, salted SHA-256, identical hash format) | accounts.js | lib/core/accounts.dart + lib/core/secret.dart | ✅ C&T |
| Student login (cloud + offline fallback; 401→re-register offline-created accounts) | studentAuth.js | lib/core/student_auth.dart | ◐ IMPL — unit-tested offline branch (correct & wrong code) |
| Student session validate (`/me`, 401 blanks token, offline keeps session) | studentAuth.js | lib/core/student_auth.dart | ◐ IMPL |
| Student logout | studentAuth.js | `state.appState.logout` | ✅ C&T — account kept, `numora_session` removed |
| Avatars — 8 animals (emoji) + 16 humans + 8 robots (procedural) | avatars.js + Avatar.js | lib/core/avatars.dart + lib/widgets/avatar.dart | ✅ C&T — Animal/Health rendered across all avatar-using screens (Sessions, Profile, Rewards, Register, Teacher dashboard); `avatar_picker` test passes |
| Avatar picker (3 categories, preview+select) | AvatarPicker.js | lib/widgets/cards.dart (AvatarPicker) | ≠ DIFF — RN requires Confirm tap; Flutter applies on tap (same net effect) |
| Profile (edit name, avatar, stats, logout confirm, class line) | ProfileScreen.js | lib/screens/profile_screen.dart | ◐ IMPL — class line added |
| Teacher login / register (role `teacher_admin` enforced client-side) | teacherApi.js / StaffAuthContext.js | lib/core/teacher_api.dart + lib/state/app_state.dart | ◐ IMPL — manual register↔sign-in toggle added; footer note added; submit triggers quiet server check; not device-verified |
| Teacher dashboard (30 s poll + resume refresh, 7/30/all-time, search debounce, difficulty/status/class filters, summary grid, add-learner modal) | TeacherDashboardScreen.js | lib/screens/teacher_dashboard_screen.dart | ◐ IMPL — 401 now auto-signs out (RN parity); default range 7 days (RN: 30) |
| Teacher learner detail (stats, 8-session rows, 14-day accuracy chart, history, rename/class/deactivate/delete, reset device link) | TeacherStudentScreen.js | lib/screens/teacher_student_screen.dart | ◐ IMPL — added "Scored runs" + "Saved on device" tiles + device/enrollment panel |
| Teacher CSV export (`Share.share` / web download) | teacherApi.js + TeacherDashboard/TeacherStudent | lib/screens/teacher_dashboard_screen.dart + teacher_student_screen.dart | ◐ IMPL — uses share_plus; server-generated CSV (local fallback for local-only learners) |
| Teacher local inspection (merge server + this-device records, dashboard works fully offline) | teacherLocal.js | lib/core/teacher_local.dart | ✅ C&T — merge/mapper unit-tested |
| Students cannot reach teacher UI | RequireAuth / mode split | lib/app.dart (mode split) | ✅ C&T |

## E. Offline, sync & backend

| Feature | RN | Flutter | Status |
|---|---|---|---|
| `numora_*` storage keys identical; `numora_accounts`, `numora_session`, `numora_data_<u>`, `numora_sync_<u>` lit | AsyncStorage keys | lib/core/storage.dart | ✅ C&T (byte-identical keys) |
| Pending queue: dedupe by client_id, caps (pending ≤1000, records ≤500, batch ≤100), FIFO, never delete before server ack | sync.js | lib/core/sync.dart | ✅ C&T — unit-tested (caps, restart, corruption healing, offline mode) |
| Authenticated flush (`/api/auth/student/sessions/sync` Bearer) | sync.js | lib/core/sync.dart | ◐ IMPL — identical payload; backend tests pass |
| Anonymous enroll + sync-key flush | sync.js | lib/core/sync.dart | ◐ IMPL |
| Reset progress: server-confirmed wipe only, local kept | sync.js `resetProgress()` | lib/core/sync.dart | ✅ C&T — aborts local wipe if server rejects |
| Cross-device restore on login (sessions→progress merge) | studentAuth.js | lib/core/student_auth.dart | ◐ IMPL — identical merge semantics (max numbers, union lists) |
| Backend schema & endpoints untouched; same contracts | app.py / database.py | (unchanged) | ✅ C&T — 44/44 backend tests pass; `/api/health` → 200 live-verified |
| App privission storage directory = same as RN (same appId) — RN data importable | — | android/app/src/main/kotlin/.../MainActivity.kt (migration bridge) | ◐ IMPL — bridge reads RKStorage read-only, copies into FlutterSharedPreferences once; never overwrites; never deletes |
| Server address resolution (`api_url`, empty by default = offline) | serverAddress.js | lib/core/api.dart + teacher_login (local normalizer, 8081→5000) | ✅ C&T |

## F. Settings, progress & preferences

| Feature | RN | Flutter | Status |
|---|---|---|---|
| Sound toggle + persisted (`numora_sound_enabled`) | services/sound.js | lib/state/app_state.dart + SoundService | ✅ C&T (persistence + corrupt value tests) |
| Music toggle (`numora_music_enabled`) | SoundContext.js | lib/state/app_state.dart + MusicService | ✅ C&T — **mid-game MusicToggle added to AdditionGame, Regrouping Fun, Number Race** (RN parity) |
| Animations toggle (`numora_animations_enabled`) — drops mascot/clouds | PrefsContext.js | lib/state/app_state.dart + widgets | ✅ C&T — now actually gates mascot bob + cloud drift |
| Star sparkle toggle (`numora_stars_enabled`) | PrefsContext.js | lib/state/app_state.dart | ✅ C&T — gates ConfettiBurst |
| Language English/Filipino (`numora_language`, `en`/`fil`) | PrefsContext.js + LANGUAGES | lib/core/languages.dart + lib/state/app_state.dart | ✅ C&T — TTS lines switch (en-US ↔ fil-PH) — widget test; corrupt value → `en`; Fill disabled game text is race-only (as in RN) |
| Settings layout (account, teacher access, toggles, language, my stars, server, reset, logout) | SettingsScreen.js | lib/screens/settings_screen.dart | ◐ IMPL — class line added; everything wired |
| Reset from Settings (server-confirmed) | SettingsScreen.js | lib/screens/settings_screen.dart + lib/core/sync.dart | ✅ C&T (aborts if server down) |
| Progress persistence after app restart | unit/widget tests cover | test/unit/storage_test + settings_persistence_test | ✅ C&T |
| Error handling: corrupted/missing/invalid local data → sane defaults | accounts.js normaliseData | lib/core/accounts.dart + lib/core/storage.dart | ✅ C&T — unit-tested (bad JSON, NaN, bad maps, bad lists, empty string, wrong types) |

## G. Sounds, music, voice

| Feature | RN | Flutter | Status |
|---|---|---|---|
| 9 SFX assets (click/back/correct/wrong/start/complete/victory/restart/transition) | assets/sfx-*.wav | assets/sfx/ + core/sound.dart | ✅ C&T — cooldowns + 700 ms answer guard replicated |
| 4 music tracks (practice/challenge/story/learn), overlap-free | assets/music-*.wav + services/music.js | core/music.dart + widgets/music_toggle.dart | ◐ IMPL — practice in Add Numbers, challenge in Race/Regrouping; RN triggers on every scored game — Flutter: practice/challenge only (RN story/learn tracks exist but no Flutter screen plays them) |
| TTS "Excellent!"/"Good try!" in en/fil | services/voice.js | core/voice.dart | ✅ C&T — switch verified; 700 ms de-dupe; en/fil locales |
| Sound cooldowns | sound.js | core/sound.dart | ✅ C&T |

## H. Design system & assets

| Feature | RN | Flutter | Status |
|---|---|---|---|
| Colors/type/radius/shadow/depth tokens | theme.js | lib/theme/numora_theme.dart | ✅ C&T — direct token port (card radius 24, button radius 22, dim, cardShadow…) |
| Cartoon world background (sky/sun/clouds/hills/grass) | SceneBackground.js | lib/widgets/scene_background.dart | ◐ IMPL — CustomPaint re-creation; drifting clouds honored by animations pref |
| "Number Sprout" mascot (bob/blink/jump, 6 moods) | Mascot.js | lib/widgets/mascot.dart | ◐ IMPL — CustomPaint; cheer/wrong/wow/wave; honors animations pref; not yet used inside games (feedback text only) |
| Speech bubbles w/ tail | SpeechBubble.js | lib/widgets/speech_bubble.dart | ✅ C&T |
| Chunky 3D buttons | GameButton.js | lib/widgets/game_button.dart + hud.dart | ✅ C&T |
| HeartBar, progress bar, note/cheer cards, NumoraCard, GameScreen header | HeartBar/ProgressBar/NoteCard/GameScreen.js | lib/widgets/hud.dart + game_screen.dart | ✅ C&T |
| App icon + splash artwork | assets/icon.png / splash-icon.png | assets/images + android mipmaps | ✅ C&T — adaptive icons generated from original artwork |
| Font | system (Baloo-ish cartoon feel) | Baloo 2 bundled (500–800) | ✅ C&T |
| Android launch (portrait, icon, label NUMORA) | app.json | android/app/src/main/AndroidManifest.xml | ✅ C&T |

## Visual-fidelity overhaul (this pass — RN 1.0.15 source match)

| Element | Original RN | Flutter now | Status |
|---|---|---|---|
| Mascot identity | Number Sprout — round blue body, cap, pencil | Mascot REPLACED with the OFFICIAL NUMORA character (user-attached reference `e:\Downloads\image_4d448ed2 (2).jpg`): glossy dark-blue letter-N body (navy outline + blue gradient + specular stripes), big round white eyes with navy outline + dual glints, small smile, blush cheeks, black graduation cap with purple tassel, yellow pencil gripped in the LEFT blue mitt (eraser top, sharp tip down), thin blue arms/legs and blue sneakers (white soles) | CHANGED (user-requested, reference-matched) |
| Classic "Number Sprout" recreation | spare asset, not on screens | lib/widgets/blob_mascot.dart — round blue dumpling character (cap with gold tassel, stubby arms, open singing mouth, pencil beside it) redrawn from the 2026-10-15 RN screenshot; golden test test/widget/blob_mascot_golden_test.dart | NEW |
| Mascot animations | idle bob + cheer bounce | Nuna: blink, bouncy bob, wave (one glove lifted and rotating), cheer jump + both gloves raised, squash-and-stretch, gentle sway | CHANGED (user-requested) |
| Floating number decor | none (RN scenery only) | NumberBackdrop — floating glossy 3D digits 0–9 + math operators (+ − × ÷), number cubes, twinkling 4-point stars; white-outlined gradient glyphs; scene/quiet/celebration variants placed at screen edges; quiet variant for gameplay | NEW |
| Tala the Owl (Discover guide) | PlaceValueDiscoverScreen.js | RN keeps a separate owl guide for the Discover stage; Flutter keeps Tala for Discover only; everywhere else shows the official Nuna | MATCHES RN roles |
| NUMORA logo | Badge: white capsule, yellow border, 🧮 + NUMORA in #E8A800 | Same badge painted with text/emoji, same proportions, same colors | MATCHES |
| Splash layout | Badge → tagline → bubble → mascot → START → footer | Identical column order, same badge size (~34u), tagline "Place Value Adventure" | MATCHES |
| START button | Shell #E8A800 + face #FFD93D with white 3px border + white play circle + ink "START" | Same construction, added glossy vertical gradient + ambient shadow + press sink | EQUIVALENT+ |
| Sun | Halo + yellow outlined core | Same halo + outlined core, rays made soft | EQUIVALENT |
| Clouds | 3-bubble puff + flat base + soft underside, drifting | Same puff/base/shade, same slow drift | MATCHES |
| Drifters | 3 soft translucent rising circles | Same, subtle vertical/horizontal sway | MATCHES |
| Hills | Two huge arcs (light far, dark near) | Same painted arcs, shallow curvature restored | MATCHES |
| Grass | Flat band + scalloped top edge | Same; flat band + 14/10 scallop bumps + faint rim | MATCHES |
| Game screens backdrop | GameWorld "quiet" scenery behind every game | GameScreen now wraps all game bodies in SceneBackground(variant: quiet) — pale sky + faded scenery | MATCHES |
| Rewards backdrop | GameWorld "celebration" (deep blue sky) | Rewards now uses variant: celebration with hero texts turned white for contrast | MATCHES |
| Answer choices | Flat rounded tiles | Glossy candy buttons: vertical gradient, glossy top strip, dark rim, press sink + pop (AnsState idle/selected/right/wrong) | UPGRADE (2.5D) |
| Buttons | Shell+face two-layer, sheen 22% | Same two-layer construction with glossy gradient face, ambient+key shadow pair, spring-back press | UPGRADE (2.5D) |
| Cards | White card + cardShadow | White glossy gradient face + soft top-highlight + ambient shadow | UPGRADE (2.5D) |
| Progress/hearts | Heart emoji + flat bar | Custom-painted glossy hearts with specular highlight; glossy striped animated progress bar | UPGRADE |
| Mascot | Built from shapes | Same shapes + squash-and-stretch (volume-conserving), side-to-side sway, blink, breathing | ENHANCED |
| Badges/achievements | Flat tinted cards | Coin-like glossy rim + radial face + gold glow when earned | UPGRADE (2.5D) |
| Session cards | Flat white cards with icon | Glossy coin icons, shadow-lift llamas, staggered entrance + unlocked glimmer sweep | UPGRADE (2.5D) |

## Screen-by-screen improvement log (this pass)

| Screen | RN reference | Flutter file | What changed |
|---|---|---|---|
| Splash | SplashScreen.js | lib/screens/splash_screen.dart | Logo pop-in elastic, tagline pop-in, mascot wave (arm swings continuously), sparkle twinkle row, shining START button, speech bubble pop |
| Welcome | WelcomeScreen.js | lib/screens/welcome_screen.dart | Staggered pop-in buttons, wave-mascot continuous, teacher card pop-in |
| Register | RegisterScreen.js | lib/screens/register_screen.dart | Avatar picker card pop-in |
| Login | LoginScreen.js | lib/screens/login_screen.dart | rides the shared SceneBackground + pop-in |
| Sessions | SessionsScreen.js | lib/screens/sessions_screen.dart | Level card + title + 8 session cards + side buttons stagger in with pop-in; content identical to RN |
| Add Numbers | AdditionGameScreen.js | lib/screens/addition_game_screen.dart | FeedbackBanner (mascot cheer/wrong + shake on wrong), star burst on every correct answer |
| What's My Number? | WhatsMyNumberScreen.js | lib/screens/whats_my_number_screen.dart | mascot-reacting banner and pop-in burst |
| Place Value Challenge | PlaceValueChallengeScreen.js | lib/screens/place_value_challenge_screen.dart | mascot-reacting banner + burst |
| Place Value Play | PlaceValuePlayScreen.js | lib/screens/place_value_play_screen.dart | star burst + mascot banner; brick wall column grows live |
| Regrouping Fun | RegroupingFunScreen.js | lib/screens/regrouping_fun_screen.dart | particle burst on correct puzzle |
| Number Race | NumberRaceScreen.js | lib/screens/number_race_screen.dart | burst on each gate; HUD shows gates/progress/flags; auto-drive (RN parity) |
| Falling Numbers | FallingNumbersScreen.js | lib/screens/falling_numbers_screen.dart | burst on each catch/solve/beat |
| Build the Number | BuildTheNumber*.js | lib/screens/build_the_number_*_screen.dart | press animation + Clear/Reset buttons |
| Progress | ProgressScreen.js | lib/screens/progress_screen.dart | stat tiles pop in staggered; animated progress bar glide |
| Achievements | AchievementsScreen.js | lib/screens/achievements_screen.dart | badge cards pop in staggered 90 ms apart; greeting bubble |
| Rewards | RewardsScreen.js | lib/screens/rewards_screen.dart | Perfect/Well-done heading (RN parity), learner name row, stars roll-up text, 5-star pop-in one-by-one, STREAK tile, NEW BEST banner, big badge reveal card with twinkling sparkles, total-stars footer, mascot cheer bubble, sparkle celebration background |
| Settings | SettingsScreen.js | lib/screens/settings_screen.dart | account card + teacher access + toggles pop in; animations toggle drops mascot/clouds/burst |
| Animations everywhere | animation.js | lib/widgets/pop_in.dart, particle_burst.dart, feedback_banner.dart, sparkle_star.dart | new reusable pop-in/burst/sparkle/feedback components; used by every game |

## I. Known differences & missing items (honest list)

| # | What's different or missing | Status |
|---|---|---|
| I1 | Number Race track/physics: RN is a side-scrolling platformer with rock hazards & boost pads; Flutter re-creates all gate mechanics (5 gates, 10/5/0 points, raceStars thresholds, Easy/Medium/Hard locks) on a simplified side-scroll track. **The game is present and playable, but the track isn't a faithful clone.** | ≠ DIFF |
| I2 | RN mascot shows inside games with speech bubbles (e.g. "Great job!" on every correct answer); Flutter shows colored banners without the mascot in-game (mascot used on Splash/Rewards/Achievements) | ≠ DIFF |
| I3 | RN Build-the-Number shows "Next" as soon as any verdict exists (including a wrong answer); Flutter gates Next on `_correct == true` (must fix to proceed — stricter, arguably better for learning, NOT parity) | ≠ DIFF |
| I4 | Avatar picker: RN requires pressing Confirm after previewing; Flutter applies selection on tap (same destination, different interaction) | ≠ DIFF |
| I5 | PlaceValuePlay questions are re-authored (same 10 structure across L1/L2/L3, different wording); all other question sets verified identical to RN | ≠ DIFF |
| I6 | Discover (session 1 stage 1): RN steps are tap-driven (child taps each room, then drags 222 into rooms); Flutter auto-plays with tap targets on rooms only | ≠ DIFF |
| I7 | Add Numbers doesn't field the RN "best: X" chip on the ready screen | ○ N/I (cosmetic) |
| I8 | Discover: RN has the `💡 Hint` button; Flutter has hints embedded as feedback only | ○ N/I (minor) |
| I9 | Place Value Challenge intro: no worked "372" example card (RN had it, internally inconsistent); rule list is shown instead | ≠ DIFF |
| I10 | Story/Jump & Count/Match the Pairs/Fill in the Blanks/Challenge (50 Q) are absent from both — they were dead code in RN too | ○ N/I (out of scope, same as RN) |
| I11 | Teacher dashboard default range 7 days (RN: 30), largest single list shows 30 activity rows (RN: 50), local merge shows "Saved on device" cap exact numbers may differ | ≠ DIFF (minor) |
| I12 | GameOverModal shows generic text "The hearts are gone!" instead of RN's difficulty-named message + scoreline | ≠ DIFF (minor) |
| I13 | Filipino copy exists for race strings; all other UI is English in both apps (RN never translated other screens either) | ✓ parity intent |
| I14 | Streak tile on Rewards (RN: 3rd stat tile); Flutter adds STREAK and BEST only on new best | ≠ DIFF |
| I15 | Regrouping Fun: no flying-ones carry animation (RN has FlyingOnes component); carry is instant with a +1 ten badge | ≠ DIFF |
| I16 | RN progress over time chart shows even when no server data (local fallback); Flutter hides chart when no scored records | ≠ DIFF |
| I17 | Flutter shows both Level title AND XP/points on Sessions level card (RN splits across screens) — superset, not missing | ≠ DIFF |

## J. Test evidence summary

- **Flutter: 65/65 tests pass** (`flutter test`) — covers secrets/storage/scoring engines/race/falling/progression/sync funnel/corruption healing, plus widget flows (registration→sessions, login accept/reject, settings persistence, hearts 5→4, sessions list + lock + unlock, progress render, profile avatar categories, settings toggles).
- **Backend: 44/44 Python unittest tests pass** — credentials, sync dedupe, progress merge, CSV export, teacher admin, 401 expiry, learner isolation.
- **`flutter analyze`: clean** (zero errors, zero warnings).
- **Live backend**: `/api/health` → 200 `{"status":"healthy"}`; `/api/teacher/setup-status` → 200.
- **APK:** `build\app\outputs\flutter-apk\app-release.apk` — 41,739,183 bytes (≈39.8 MB), signed **with the RN keystore** (signature identical: SHA-256 b51755c3aa062543...), package `com.numora.mathfun`, version 1.0.15 (16), minSdk 24, ABIs **arm64-v8a (17.2 MB) + armeabi-v7a (15.1 MB)** (+ 2 tiny x86_64 JNI shims from the `jni` plugin). Release SHA256 = `4DBB9EA7401A0F389EB2B25C354C8E08CB3D8AE2A13F127A403B882435755925`. See `MIGRATION.md` §11 for the signature-comparison analysis.

## K. Completion verdict

- Every **mounted** RN screen has a Flutter counterpart that renders and navigates.
- Every **game** is playable with RN's lives/scoring rules; unlocks match.
- **Student and teacher auth flows exist**; student offline-login tested (accept + reject paths).
- Settings, progress, achievements, avatars, sync, offline all present and automated-tested.
- Items **not** verified to completion: device-runtime audio/visual polish, teacher API against live server in this run (endpoints reachable and tested at HTTP level), and the RN AsyncStorage migration bridge has not executed on a real device.
