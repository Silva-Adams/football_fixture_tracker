# Project Context: Flutter Football Fixture Tracker

> **AI Assistant Instructions:** This document is the source of truth for this Flutter project's architecture and current state. Follow the conventions, folder structure and rules below when generating or modifying code. **Read Section 6 ("Rules / Do not break") before changing anything in `core/` or the data layer.**

_Last updated: 2026-11-27_

---

## 1. Project Overview
A cross-platform Flutter mobile app for browsing football (soccer) fixtures, live scores, match statuses and competition schedules, one day at a time.

**Status:** Steps 1–3 are complete. The app loads real fixtures from football-data.org and runs on a physical Android phone (Samsung SM-A336E, Android 16), verified with HTTP 200 responses.

### Tech Stack (as implemented)
| Area | Choice | Notes |
|---|---|---|
| Framework | Flutter 3.50 (stable), Dart SDK `^3.14.0` | |
| UI library | `material_ui` | **This is Flutter's Material package in this Flutter version.** Import `package:material_ui/material_ui.dart`. Do NOT remove it from `pubspec.yaml`. |
| State management | `flutter_riverpod` ^3.5.0 | Manual providers, **no code generation** (no `riverpod_annotation` / `build_runner`). |
| Networking | `dio` ^5.11.1 | Repository pattern. |
| Data modeling | Hand-written immutable classes + manual `fromJson` factories | **No `freezed` / `json_serializable`.** |
| Date/time formatting | `MaterialLocalizations` | No `intl` dependency. |
| Local caching / offline | In-memory only (Riverpod `keepAlive` + TTL) | Persistent storage (`shared_preferences` / `hive_ce` / `drift`) is still planned. |

---

## 2. Folder Architecture (Feature-First, actual files)

```text
lib/
├── main.dart                              # ProviderScope → FootballFixtureApp (MaterialApp, light/dark theme, home: FixturesScreen)
├── core/
│   ├── constants/api_constants.dart       # baseUrl, /matches endpoint, X-Auth-Token header, apiKey from --dart-define, timeouts
│   ├── errors/failures.dart               # sealed Failure: Network/Unauthorized/RateLimit/Server/Parsing
│   ├── network/
│   │   ├── dio_client.dart                # createDioClient(): base options + interceptor adding the API key; debug LogInterceptor (headers hidden)
│   │   └── network_providers.dart         # dioProvider
│   ├── theme/app_theme.dart               # Material 3, seed pitch green 0xFF1B7F3B, light + dark; live/halfTime badge colors
│   └── utils/
│       ├── date_utils.dart                # AppDateUtils: toApiDate (YYYY-MM-DD), isSameDay, dateOnly
│       └── date_formatters.dart           # DateFormatters: kickoff() (respects 12/24h device setting), dayLabel() (Today/Yesterday/Tomorrow/date)
└── features/fixtures/
    ├── domain/
    │   ├── entities/fixture.dart          # Fixture, Team, League, MatchStatus enum (isLive, hasStarted)
    │   └── repositories/fixtures_repository.dart   # abstract FixturesRepository.getFixturesByDate(localDate)
    ├── data/
    │   ├── models/                        # FixtureModel, TeamModel, LeagueModel (extend entities, fromJson)
    │   ├── datasources/fixtures_remote_data_source.dart   # GET /matches?dateFrom&dateTo
    │   └── repositories/fixtures_repository_impl.dart      # ±1-day UTC window, local-day filter, sort, DioException → Failure
    └── presentation/
        ├── providers/fixtures_providers.dart   # all Riverpod providers (see Section 4)
        ├── screens/fixtures_screen.dart        # the main screen
        └── widgets/
            ├── date_selector.dart         # ‹ [date label → date picker] ›
            ├── fixture_card.dart          # Home [crest]  score/kickoff + badge  [crest] Away
            ├── league_header.dart         # emblem + competition name · country
            ├── match_status_badge.dart    # LIVE / HT / FT / PST / SUSP / CANC / AWD pills
            └── team_crest.dart            # network image with shield placeholder/fallback

test/
├── widget_test.dart                                   # FixturesScreen widget tests (4)
└── features/fixtures/
    ├── data/fixtures_data_test.dart                   # model parsing + repository tests (8)
    └── presentation/fixtures_providers_test.dart      # provider tests (8)
```

Other project files added/changed:
- `dart_defines.json` holds the API key. It is **gitignored**; never commit it.
- `.gitignore` has `dart_defines.json` and `.env` added.
- `.vscode/launch.json` has two configs: "Football Fixtures" (device) and "Football Fixtures (Chrome)" (web on port 80).
- `.idea/runConfigurations/main_dart.xml`: the Android Studio run config, which passes `--dart-define-from-file=dart_defines.json`.
- `android/app/src/main/AndroidManifest.xml` has the `INTERNET` permission added (previously only in the debug/profile manifests).

---

## 3. Data & API

### Provider: football-data.org v4 (chosen)
- **Base URL:** `https://api.football-data.org/v4`
- **Auth:** header `X-Auth-Token: <key>`
- **Endpoint used:** `GET /matches?dateFrom=YYYY-MM-DD&dateTo=YYYY-MM-DD`. This returns matches from **all** competitions the free tier allows; there's no per-league call. The date range is at most 10 days per request.
- **Free tier limits:** 10 requests/minute; about 12 competitions (e.g. Premier League, Championship, Champions League, La Liga, Serie A, Bundesliga, Ligue 1, Eredivisie, Primeira Liga, Brasileirão, Copa Libertadores, World Cup/Euros).
- **No live minute:** live matches only have status `IN_PLAY` / `PAUSED`. The UI therefore shows LIVE / HT, not "67'".
- **Crests/emblems** are PNG URLs (`crests.football-data.org/...png`), shown with `Image.network`. No SVG package is needed.
- **Undecided knockout slots** come back with null team fields. These parse as "TBD".
- **Status mapping:** `SCHEDULED`/`TIMED` → scheduled; `IN_PLAY`/`LIVE`/`EXTRA_TIME`/`PENALTY_SHOOTOUT` → live; `PAUSED` → halfTime; `FINISHED`, `POSTPONED`, `SUSPENDED`, `CANCELLED`, `AWARDED` map to the matching status; anything else → unknown.
- **Score:** `score.fullTime.home/away` (during live matches this holds the current score).

Alternatives considered: API-Football (best coverage, but only 100 requests/day) and API-Ninjas (less live detail).

### Implementation rules
- **API key:** never hardcode it in `lib/`. `ApiConstants.apiKey = String.fromEnvironment('FOOTBALL_API_KEY')`. The argument is the **name** of the variable, not the key itself. The value comes from `dart_defines.json` via `--dart-define-from-file`.
- **Timezones:** `utcDate` is parsed with `DateTime.parse(...).toLocal()`, so all `Fixture.kickoffTime` values are local.
- **Local day vs UTC day:** the API filters by UTC date, but users pick a local day. The repository fetches **the selected day ±1 day** in one request, then keeps only fixtures whose local kickoff falls on the selected day. (Verified on real data: 01:00 and 02:00 local kickoffs are late UTC games from the previous day, and they appear under the correct day.)
- **Errors:** `FixturesRepositoryImpl` converts `DioException` to `Failure`. Timeouts and connection errors → `NetworkFailure`; 400/401/403 → `UnauthorizedFailure`; 429 → `RateLimitFailure`; other codes → `ServerFailure`; bad JSON → `ParsingFailure`.

---

## 4. State Management (Riverpod, `presentation/providers/fixtures_providers.dart`)
| Provider | Type | Purpose |
|---|---|---|
| `dioProvider` (core/network) | `Provider<Dio>` | Shared HTTP client. |
| `fixturesRemoteDataSourceProvider`, `fixturesRepositoryProvider` | `Provider` | Data-layer wiring. **Override `fixturesRepositoryProvider` in tests.** |
| `clockProvider` | `Provider<DateTime Function()>` | Source of "now". Override in tests to pin today's date. |
| `selectedDateProvider` | `NotifierProvider<SelectedDateNotifier, DateTime>` | Day being viewed (local, time stripped). Methods: `next()`, `previous()`, `today()`, `select(date)`. Uses calendar arithmetic, so it's safe across daylight-saving changes. |
| `fixturesByDateProvider(date)` | `FutureProvider.autoDispose.family` | Fetches one day's fixtures. Cached with `keepAlive` for **30 min (past days)** or **5 min (today/future)** after nothing is watching. Refetches **every 60 s while any match is live**. |
| `groupedFixturesProvider` | `Provider.autoDispose<AsyncValue<Map<League, List<Fixture>>>>` | Selected day's fixtures grouped by league, in kickoff order. |

- **Retry policy (`fixturesRetry`):** only `NetworkFailure` is retried, twice, with 2 s and 4 s waits. Riverpod 3 retries every failure up to 10 times by default, which would use up the free quota on 429 errors.
- **Pull-to-refresh:** `ref.invalidate(fixturesByDateProvider(date)); await ref.read(fixturesByDateProvider(date).future);`.

---

## 5. UI (`FixturesScreen`)
- **AppBar:** title "Fixtures", a "Jump to today" button when another day is selected, and `DateSelector` below it.
- **Changing day:** ‹ › buttons, tapping the date label to open a date picker, or swiping left/right on the list.
- **States:**
  - Loading: a spinner.
  - Data: league headers with fixture cards.
  - Empty: a "No fixtures" message.
  - Error: a message plus a **Try again** button.
  - Refresh failed while data was already shown: a warning banner above the existing data.
- **Error messages:**
  - In a browser, a network error explains the CORS fix (see Section 7).
  - A 403 with no key configured tells you to run with `--dart-define-from-file=dart_defines.json`.
- **FixtureCard:**
  - Shows the score once a match has started, otherwise the kickoff time.
  - Winners are bold and live scores are red.
  - Postponed or cancelled kickoff times are struck through.
  - Each card has a screen-reader label.
- **Theme:** light and dark, following the system setting.

---

## 6. Rules / Do Not Break
1. **Do not hardcode the API key** anywhere in `lib/`, and do not put the key inside `String.fromEnvironment(...)`. It must stay `String.fromEnvironment('FOOTBALL_API_KEY')`.
2. **Keep the endpoint as `/matches`.** `baseUrl` already ends in `/v4`, so endpoints must **not** start with `/v4` again. That produced `/v4/v4/...` and a 404. Do not switch to `/competitions/{code}/matches` without updating the repository, tests and this document.
3. **Keep `material_ui`** in `pubspec.yaml`; it is Flutter's Material library here.
4. **Keep the custom `retry`** on `fixturesByDateProvider`, to protect the free quota.
5. **Keep the ±1-day fetch plus local-day filter** in the repository.
6. Use **manual providers and manual `fromJson`**, with no code generation, unless the team decides otherwise.
7. Run `flutter analyze` and `flutter test` after changes. Current baseline: **no issues, 20/20 tests passing**.

---

## 7. Running the App
The key lives in `dart_defines.json` at the project root, which is gitignored:
```json
{ "FOOTBALL_API_KEY": "your_key_here" }
```
- **Android Studio:** the shared `main.dart` run config already passes `--dart-define-from-file=dart_defines.json`. Just press Run.
- **VS Code:** use the "Football Fixtures" launch config, or "Football Fixtures (Chrome)" for the browser.
- **Command line (phone/emulator):** `flutter run --dart-define-from-file=dart_defines.json`
- **Command line (browser):** `flutter run -d chrome --dart-define-from-file=dart_defines.json --web-hostname=localhost --web-port=80`

### Troubleshooting (problems we hit and fixed)
| Symptom | Cause | Fix |
|---|---|---|
| No matches; app sends no key | The key was pasted *inside* `String.fromEnvironment('...')`, which looks up a variable with that name and finds nothing | Restored `String.fromEnvironment('FOOTBALL_API_KEY')` and moved the key to `dart_defines.json` |
| No matches in Chrome/Edge; "check your internet" | **CORS:** football-data.org only allows the browser origin `http://localhost` (port 80). Flutter web uses a random port, so the browser blocks requests | Run web on `--web-hostname=localhost --web-port=80` (VS Code "Chrome" config). The app now shows a clearer message in this case |
| 404 on phone, URL `/v4/v4/competitions/PL/matches` | A temporary code edit added `/v4` twice and changed the endpoint | Code restored to `/matches` (see Rule 2) |
| 403 on phone | App was run from Android Studio **without** the key file, so no `X-Auth-Token` was sent | Android Studio run config now passes `--dart-define-from-file=dart_defines.json` |
| (Would affect installed APKs) no network at all | `INTERNET` permission was only in the debug/profile manifests | Added to `android/app/src/main/AndroidManifest.xml` |

---

## 8. Roadmap
- [x] Mapped out the feature-first folder architecture.
- [x] Evaluated free football data APIs and their rate limits.
- [x] **Step 1: Data layer** (football-data.org, models, data source, repository, error mapping).
- [x] **Step 2: State management** (Riverpod providers, caching with TTL, live refresh, retry policy).
- [x] **Step 3: UI vertical slice** (FixturesScreen, FixtureCard, LeagueHeader, MatchStatusBadge, DateSelector, theme).
- [x] Verified on a real device (Samsung SM-A336E) against the live API.
- [ ] **Next ideas:**
  - Match details screen (tap a card).
  - League filter or favourite teams.
  - Offline cache (`hive_ce` / `drift`).
  - App icon and name (the Android label is still `football_fixture_tracker`).
  - Push to a remote (e.g. a private GitHub repo) for an off-PC backup.
- [x] Git repository set up on branch `main` with a first commit (`dart_defines.json` and build output are ignored; `.idea/runConfigurations/` is tracked).

---

## 9. Change Log
- **2026-11-26: Step 1 (data layer).**
  - Added `dio`.
  - Created `core/constants`, `core/errors`, `core/network/dio_client.dart`, `core/utils/date_utils.dart`.
  - Created the domain entities and repository interface; the data models, remote data source and repository implementation.
  - Added 8 tests.
- **2026-11-26: Step 2 (state management).**
  - Added `flutter_riverpod` 3.5.
  - Created `network_providers.dart` and `fixtures_providers.dart`.
  - Wrapped the app in `ProviderScope`.
  - Added 8 provider tests.
- **2026-11-26: Step 3 (UI).**
  - Fixed the API key setup and created `dart_defines.json` (gitignored).
  - Checked the key and the real response format against the live API.
  - Added `clockProvider`, the theme, date formatters, 5 widgets and `FixturesScreen`.
  - Replaced the counter demo in `main.dart` and `widget_test.dart`.
  - Added `.vscode/launch.json`.
  - Confirmed the live API parses correctly (40 fixtures for 28 Nov).
- **2026-11-27: Fixes after "matches can't be retrieved".**
  - Found the browser CORS problem; added the Chrome launch config on port 80 and the web-specific error message.
  - Added the `INTERNET` permission to the main Android manifest.
  - Diagnosed the phone's 404 and 403 errors from the device logs.
  - Added `--dart-define-from-file=dart_defines.json` to the Android Studio run config.
  - Ran the app on the Samsung phone: `GET /matches` returned **200**.

---

## 10. How to Use This File with an AI Assistant
Keep this file in the project root. When starting a chat (e.g. Android Studio's Gemini panel), reference it directly:
> *"Read @project_context_for_android_studio.md and help me add a match details screen."*

After making changes, update **Section 8 (Roadmap)** and **Section 9 (Change Log)**.
