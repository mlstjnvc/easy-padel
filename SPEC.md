# Spec: Easy Padel — Garmin padel scorekeeper

Status: **APPROVED** (2026-12-01)
Last updated: 2026-12-01

## Objective

A Garmin Connect IQ **device app** for the fenix 7 and later compatible watches (see [Device Compatibility](#device-compatibility)). A player wears it during a padel match to:

1. **Keep score**: points, games, sets, tiebreaks, the match result, and **which team is serving**.
2. **Show the time of day** (real time) on the match screen at all times.
3. **Show elapsed match time** on the match screen at all times.
4. **Record the match as a Garmin activity** (Racket › Padel) with heart rate, calories, duration, and the final score, saved to Garmin Connect.

**User:** a recreational or club padel player who wants to stop arguing about the score and get the session logged without a phone.

**Success looks like:** a full best-of-3 match can be scored from the watch alone, with one input per point, without looking for more than a glance. The result then shows up in Garmin Connect as a padel activity with the score attached.

### User stories

- As a player, I can start a match with the defaults (advantage, full third set) without changing anything, or change them first.
- As a player, the last step before the match starts is choosing who serves first: US or THEM.
- As a player, I always see which team is serving.
- As a player, I add a point to my team or the opponents with one tap or one button press.
- As a player, I undo the last point when I mis-tap. I can undo repeatedly, back to the start of the match, and the serve indicator is restored too.
- As a player, I can see the score, server, time of day, elapsed time, and my live heart rate on one screen.
- As a player, I can pause and resume the match (water break), and the elapsed time stops while paused.
- As a player, I see who won and the final set scores when the match ends, then choose whether to save or discard the activity.
- As a player, if I accidentally leave the app mid-match, I can resume the same match when I reopen it.

## Scoring Rules (domain contract)

| Rule | Behaviour |
|---|---|
| Points | 0 → 15 → 30 → 40 → game |
| Deuce, **Advantage** mode *(default)* | At 40–40: point → `AD`; same team scores again → game; other team scores → back to 40–40 |
| Deuce, **Golden point** mode | At 40–40, the next point wins the game |
| Set | First to 6 games with a 2-game lead (6–4, 7–5) |
| Tiebreak | At 6–6: tiebreak to 7, win by 2; set recorded as 7–6 |
| Match | Best of 3 sets; first team to 2 sets wins |
| Deciding set, **Full set** mode *(default)* | 3rd set played like sets 1–2 |
| Deciding set, **Super tiebreak** mode | At 1–1 in sets, a super tiebreak to 10, win by 2, replaces set 3 |
| Match end | No further points accepted (only undo) |
| Undo | Reverts exactly one point, including crossing game, set, and match boundaries |

### Serve Rules (team-level)

| Rule | Behaviour |
|---|---|
| First server | Chosen in setup (US / THEM). There is no default; the player must pick. |
| Regular games | The serving team alternates every game, carrying over across sets |
| Tiebreak / super tiebreak | The team whose turn it is serves point 1. After that, serve alternates every 2 points (pattern A, BB, AA, BB…) |
| After a tiebreak | The team that **received** first in the tiebreak serves the first game of the next set |
| Derivation | The server is part of `MatchState`, so undo restores it automatically |

Only the serving *team* is tracked. Which player within the team serves, and side switches, are out of scope.

**Out of scope for v1:** which player serves within a team, side-switch reminders, per-point stats (winners and errors), custom set lengths (such as 4-game sets), and custom team names.

## Screens & Input

### Match screen: split vertically (two columns)

The screen is divided by a vertical line: **US on the left, THEM on the right.** Each column stacks that team's score. The shared info sits above and below the columns.

```
                 14:32                 ← real time (respects 12/24h)
          ┌───────────┬───────────┐
          │    US  ●  │   THEM    │    ← team label, ● = serving team
          │           │           │
          │    40     │    AD     │    ← points (largest font); TB/STB pts in tiebreak
          │           │           │
          │     3     │     2     │    ← games in current set
          │   6   4   │   4   6   │    ← completed sets
          └───────────┴───────────┘
               ⏱ 1:47:12               ← elapsed (H:MM:SS)
             ● REC   ♥ 142             ← recording state, live heart rate (bpm)
```

- **Heart rate:** the live wrist or strap HR from `Sensor`, refreshed every second along with the elapsed time. It shows `♥ --` while there's no reading yet. The same HR stream is recorded into the activity.
- In a tiebreak, the points row shows the raw count (`5`, `3`), and a `TB` or `STB` marker appears above the columns.
- When paused, `PAUSED` replaces `● REC`, and the elapsed time is dimmed.

### Other screens

| Screen | Purpose |
|---|---|
| **Start screen** | Dark green (`005500`), "Easy Padel" above the centered logo and "ml2stjnvc" below it, both white. Shown 1.5 s or until any button or tap, then Resume (if a match is stored) or Setup. |
| **Setup** | Step 1, a menu with the current rules (defaults: **Advantage, Full third set**; afterwards the last-used values): `Start ▶`, `Deuce: Advantage`, `3rd set: Full set`. Selecting `Start` leads to step 2. |
| **Who serves first?** | The final step: `US` / `THEM`. Choosing one starts the match, the elapsed timer, and activity recording. |
| **Pause menu** | Resume / End match & save / Discard. |
| **Summary** | Winner, set scores, total duration. START opens Save / Back to match / Discard (Discard asks to confirm), like the native stop menu. BACK returns to the match and undoes the winning point. Other keys and taps do nothing. |

### Input mapping (fenix 7: touch + 5 buttons)

| Action | Button | Touch |
|---|---|---|
| Point to **US** | UP (middle-left) | Tap the **left** half |
| Point to **THEM** | DOWN (lower-left) | Tap the **right** half |
| Undo last point | BACK (lower-right) | — |
| Stop / pause menu | START (upper-right), or long-press UP (`MENU`) | — |
| Exit app | Only through the pause menu. BACK never exits during a match. | — |

UP and DOWN score, so both scoring buttons sit under the left thumb. START keeps its usual Garmin role: it stops the activity and opens the pause menu (Resume / End match & save / Discard), the same flow as a built-in activity.

⚠ **Implementation risk:** a long-press of UP must **not** also award a point to US. Score on key *release* only when the press was shorter than the long-press threshold, using `onKeyPressed` / `onKeyReleased` timing. Covered by a manual test in the simulator and on device.

Each point gives a short vibration (if vibration is enabled), and a different pattern when a game or set is won. Touch may be disabled by the user's system settings during activities, so **buttons are the primary path and must be enough on their own.**

## Layout Customisation (developer guide)

All match-screen geometry lives in **one data file per screen size**, never hard-coded in `MatchView.mc`. Developers change the layout by editing JSON and do not touch drawing code.

**How it works** (full key reference: [`docs/LAYOUT.md`](docs/LAYOUT.md))

- `resources/layouts/match_layout.json` is loaded as a `<jsonData id="MatchLayout">` resource and holds the default layout. Every position and size is a **fraction of screen width or height (0.0–1.0)**, so one file fits every round screen.
- `MatchLayout.mc` reads it into a typed object with a fallback for every key. `MatchView.mc` and `SummaryView.mc` contain no coordinates; they only call `layout.y(...)`, `layout.font(...)`, `layout.color(...)` and similar.
- Per-resolution overrides go in qualified resource folders (for example `resources-round-454x454/layouts/`), which the build picks up automatically. An override folder needs **both** `layouts.xml` and `match_layout.json`, and the JSON replaces the default as a whole (no merging).

`docs/LAYOUT.md` is the source of truth for every key, the override steps, and a common-changes table.

## Device Compatibility

**Answer to "per model, or all at once?" All at once.** A single Connect IQ project and a single `.iq` package can target many devices. You list each device id in `manifest.xml`; there's no per-model codebase. Per-model work is only needed in three cases:

1. **Screen size:** handled by fraction-based layout. A per-resolution override is only needed if something looks off. There are about 5 resolutions across the family (240, 260, 280 MIP; 390/416/454 AMOLED).
2. **Fonts:** fonts differ per device, so the layout uses the system `Graphics.FONT_*` sizes rather than custom fonts. These scale per device automatically.
3. **Testing:** each device must have its profile downloaded in the SDK Manager and should be checked at least once in the simulator. In practice that's one device per resolution, not every model.

**v1 target list** (changed 2026-12-02, decision 16: only the tactix Delta is added for now):

| Watch | Device id | Screen | Input | Connect IQ |
|---|---|---|---|---|
| fēnix 7 | `fenix7` | 260×260 MIP | touch + 5 buttons | 5.x |
| tactix Delta (Sapphire, Solar, Solar Ballistics) | `fenix6xpro` (shared with fēnix 6X Pro / quatix 6X) | 280×280 MIP | **5 buttons, no touch** | 3.4 |

Because of the tactix Delta, `minApiLevel` is **3.4.0**. Every API the app uses (`ActivityRecording` with `SPORT_RACKET` / `SUB_SPORT_PADEL`, `FitContributor`, `Menu2`, `Storage`, key press/release events) exists at 3.4. Every action has a button, so the app works fully without touch.

The epix 2 and fenix 8 families (and the rest of the fenix 7 family) are deferred. They can be added later the same way, behind *Ask first*.

**Build order:** develop and test on `fenix7` first, then add each further watch by downloading its profile, adding its id to the manifest, running `make test DEVICE=<id>`, and checking the layout in the simulator. Other families (Forerunner, Venu, enduro, and so on) can be added later the same way, behind *Ask first*.

**AMOLED note:** use the same high-contrast palette (white on black). It reads well on both MIP and AMOLED. No always-on mode is needed, since a device app keeps the display active only during its own use.

## Tech Stack

- **Platform:** Garmin Connect IQ, device app (`type="watch-app"`)
- **Language:** Monkey C
- **SDK:** Connect IQ SDK 9.3.0 (installed in `~/Library/Application Support/Garmin/ConnectIQ/Sdks/connectiq-sdk-mac-9.3.0-…`)
- **Min API level:** 5.0 (fenix 7 reports CIQ 5.2.0)
- **Key Toybox modules:** `WatchUi`, `Graphics`, `System` (clock and settings), `Timer` (1 s UI refresh), `ActivityRecording` (`SPORT_RACKET` = 64, `SUB_SPORT_PADEL` = 85), `FitContributor` (score fields), `Sensor` (HR), `Application.Storage` (persistence), `Attention` (vibration), `Test` (unit tests)
- **Permissions:** `Fit`, `FitContributor`, `Sensor`. **No `Positioning`:** GPS stays off.
- **No third-party dependencies.**

### Score in Garmin Connect

When the session is saved, `FitContributor` writes these session-level developer fields:

| Field | Type | Example |
|---|---|---|
| `score` | string (≤ 32 chars) | `6-4 3-6 7-5` (from US perspective) |
| `sets_us` / `sets_them` | uint8 | `2` / `1` |
| `result` | string | `WIN` / `LOSS` / `UNFINISHED` |

Labels and units are defined in `resources/fit/fitcontributions.xml`.

⚠ Garmin Connect displays custom developer fields only for apps **installed from the Connect IQ Store**. With a sideloaded build, the fields are written to the FIT file, but Connect may not show them. Verify this by inspecting the FIT file. Publishing to the Store stays behind *Ask first*.

## Commands

All commands assume the SDK `bin` is on `PATH`:

```bash
export CIQ_SDK="$HOME/Library/Application Support/Garmin/ConnectIQ/Sdks/connectiq-sdk-mac-9.3.0-2026-10-20-95888f262"
export PATH="$CIQ_SDK/bin:$PATH"
```

```bash
# One-time: generate a developer signing key (git-ignored)
openssl genrsa -out developer_key.pem 4096
openssl pkcs8 -topk8 -inform PEM -outform DER -in developer_key.pem -out developer_key.der -nocrypt

# Build for the simulator / sideloading (DEVICE defaults to fenix7)
monkeyc -d fenix7 -f monkey.jungle -o bin/fenix7/EasyPadel.prg -y developer_key.der -l 3 -w

# Run in the simulator
connectiq &                                   # start the simulator
monkeydo bin/fenix7/EasyPadel.prg fenix7

# Unit tests
monkeyc -d fenix7 -f monkey.jungle -o bin/fenix7/EasyPadel-test.prg -y developer_key.der -l 3 --unit-test
monkeydo bin/fenix7/EasyPadel-test.prg fenix7 -t

# Release package (.iq): all manifest devices in one file
monkeyc -e -f monkey.jungle -o bin/EasyPadel.iq -y developer_key.der -l 3 -r
```

These get wrapped in a `Makefile`: `make build`, `make run`, `make test`, and `make package`, each accepting `DEVICE=<id>`.

**Sideload to a real watch:** connect it over USB, then copy `bin/<device>/EasyPadel.prg` to `GARMIN/APPS/`. macOS needs an MTP tool such as OpenMTP.

## Project Structure

```
manifest.xml              → app id, type, products, permissions, min API
monkey.jungle             → build config
Makefile                  → build / run / test / package shortcuts
docs/
  LAYOUT.md               → layout JSON reference + screenshots per resolution
resources/
  strings/strings.xml     → all user-visible text
  drawables/              → launcher icon
  menus/                  → setup, server, pause menus
  layouts/match_layout.json → default match-screen geometry (jsonData)
  fit/fitcontributions.xml  → FIT developer field labels
resources-round-WxH/      → optional per-resolution layout overrides
source/
  EasyPadelApp.mc         → AppBase: lifecycle, restore persisted match
  model/                  → PURE logic, no WatchUi/Graphics imports
    MatchConfig.mc        → deuce mode, deciding-set mode, first server
    MatchState.mc         → snapshot: sets, games, points, server, phase, winner
    ScoreEngine.mc        → pointTo(team), undo(), history stack
    MatchClock.mc         → elapsed time from timestamps, pause/resume
    ScoreFormatter.mc     → state → display strings ("15", "AD", "6-4 3-6")
  view/
    MatchLayout.mc        → typed wrapper around the layout JSON
    SetupMenu.mc / ServerMenu.mc / PauseMenu.mc (+ delegates)
    MatchView.mc / MatchDelegate.mc
    SummaryView.mc / SummaryDelegate.mc
  platform/
    SessionRecorder.mc    → ActivityRecording + FitContributor fields
    MatchStore.mc         → save/load config + history via Application.Storage
test/
  ScoreEngineTest.mc      → scoring + serve rules
  MatchClockTest.mc
  ScoreFormatterTest.mc
  MatchStoreTest.mc
bin/                      → build output (git-ignored)
tasks/                    → plan.md, todo.md
```

**Rule:** `source/model/` must not import `WatchUi`, `Graphics`, `ActivityRecording`, or `FitContributor`. All scoring, serving, and timing logic stays unit-testable without the UI.

## Code Style

```monkeyc
import Toybox.Lang;

module Padel {
    enum Team { TEAM_US = 0, TEAM_THEM = 1 }
}

//! Pure scoring engine. Holds the history of states so undo is trivial.
class ScoreEngine {
    private var _config as MatchConfig;
    private var _history as Array<MatchState>;

    function initialize(config as MatchConfig) {
        _config = config;
        _history = [MatchState.initial(config.firstServer)] as Array<MatchState>;
    }

    //! Awards a point and returns the new current state (score + server).
    //! No-op (returns current state) if the match is already over.
    function pointTo(team as Padel.Team) as MatchState {
        var current = currentState();
        if (current.isFinished()) {
            return current;
        }
        var next = current.withPointTo(team, _config);
        _history.add(next);
        return next;
    }

    function undo() as MatchState {
        if (_history.size() > 1) {
            _history = _history.slice(0, -1);
        }
        return currentState();
    }

    function currentState() as MatchState {
        return _history[_history.size() - 1];
    }
}
```

- Classes are `PascalCase`, functions and variables `camelCase`, private members `_prefixed`, constants and enums `UPPER_SNAKE`.
- Every variable, parameter, and return value has a type annotation. Code compiles with strict type checking (`-l 3`) and no warnings.
- All user-visible strings live in `resources/strings/strings.xml`. All geometry and colors live in the layout JSON.
- Use `//!` doc comments on public functions.
- Views only draw. Delegates only translate input into engine calls. The engine and clock never touch the UI.
- Elapsed time is always computed as `now − start − pausedTotal` from stored timestamps. It is never counted by incrementing on each timer tick.

## Testing Strategy

- **Framework:** the Connect IQ `Toybox.Test` module, with `(:test)`-annotated functions, run through `monkeydo … -t` in the simulator.
- **Location:** `test/*.mc`.
- **Unit tests (required, TDD): `ScoreEngine`**, covering every row of both rules tables:
  - points progression; the advantage → deuce → advantage → game cycle; golden point at 40–40
  - 6–4, 7–5, 6–6 → tiebreak → 7–6, tiebreak win-by-2 (8–6)
  - match won 2–0 and 2–1 (full third set); super tiebreak at 1–1 to 10, win-by-2 (11–9)
  - serve: alternates each game and across sets; the tiebreak A/BB/AA pattern; the first server of the set after a tiebreak; super tiebreak serve
  - no points accepted after match end; undo across game, set, tiebreak, and match-end boundaries (score **and** server restored); undo at 0–0 is a no-op
  - the default config is Advantage + Full set
- **Unit tests:** `MatchClock` (pause and resume excluded from elapsed time, H:MM:SS past 1 h), `ScoreFormatter` (including the FIT `score` string ≤ 32 chars), the `MatchStore` round-trip, and `MatchLayout` (parses the default JSON; the touch zone follows the `sides` swap).
- **Coverage target:** every public function in `source/model/` has at least one test. UI and recording code are verified manually.
- **Manual, in the simulator:** layout on fenix7 (later, one device per resolution), button and touch input, menus, summary, and the activity FIT file (simulator *File › Save FIT session*, then check the developer fields).
- **Manual, on device (before calling v1 done):** one full match on a fenix 7 → the activity appears in Garmin Connect as Padel with HR.

## Boundaries

- **Always:**
  - Write or extend the `ScoreEngine` tests before changing scoring or serve logic.
  - Run `make test` and `make build` with zero warnings before every commit.
  - Keep `source/model/` free of UI and platform imports.
  - Persist match state after every point.
  - Keep geometry in the layout JSON.
- **Ask first:**
  - Adding devices outside the v1 target list.
  - Adding permissions (for example `Positioning`, `Communications`).
  - Raising the min API level.
  - Changing scoring or serve rules, defaults, or the input mapping.
  - Adding a phone companion or any network use.
  - Publishing to the Connect IQ Store.
- **Never:**
  - Commit `developer_key.*` or anything in `bin/`.
  - Let BACK exit the app mid-match without confirmation.
  - Delete or skip failing tests to get green.
  - Count elapsed time by incrementing on each timer tick.
  - Hard-code coordinates in view code.

## Success Criteria

1. `make build` and `make test` succeed with strict type checking and no warnings, and every scoring- and serve-rule test passes.
2. A fresh install defaults to Advantage + Full third set. A match can be started by pressing Start and then choosing the first server, with no other changes.
3. In the simulator (fenix7), a complete match can be scored with buttons only, in both deuce modes and both deciding-set modes. The displayed score and serve indicator match the rules tables at every step.
4. The match screen is split vertically: US on the left, THEM on the right. It always shows: time of day (updates within 1 s of the minute change, respects the 12/24h setting); elapsed time in H:MM:SS, updating every second and frozen while paused; the score; the serve indicator; and live heart rate (bpm, updating every second, `--` when there's no reading).
5. Undo reverts exactly one point, including the serve indicator, across game, set, tiebreak, and match-end boundaries.
6. Tapping the left or right half awards points the same way as UP and DOWN. START opens the pause menu (and pauses), as does a long-press of UP, which never awards a point. After swapping `sides` in the JSON, the touch zones follow.
7. Changing a value in `match_layout.json` (for example `clock.y`) changes the rendered screen with no code change. `docs/LAYOUT.md` documents every key.
8. The saved activity is sport Racket / sub-sport Padel. Its duration matches the elapsed time within 2 s, and it contains HR on device plus the `score`, `sets_us`, `sets_them`, and `result` developer fields (verified in the FIT file).
9. Leaving the app mid-match and relaunching it offers to resume, and restores the exact score, server, and elapsed time (the gap counts as paused).
10. The app sideloads onto a physical fenix 7, and one full match is scored end-to-end without a crash.
11. *(Phase 2: multi-device)* The `.iq` package builds for every device in the v1 target list, and one device per resolution passes a visual check in the simulator.

## Decisions Log

| # | Decision | Date |
|---|---|---|
| 1 | Deuce mode is configurable; **default Advantage** | 2026-12-01 |
| 2 | Best of 3, 6–6 tiebreak; 3rd set configurable; **default Full set** | 2026-12-01 |
| 3 | Input: touch + buttons, with buttons primary | 2026-12-01 |
| 4 | Record a Garmin activity (Racket / Padel) | 2026-12-01 |
| 5 | Team labels fixed as US / THEM | 2026-12-01 |
| 6 | Serve indicator in v1; first server chosen as the last setup step | 2026-12-01 |
| 7 | Final score written to FIT developer fields | 2026-12-01 |
| 8 | GPS off | 2026-12-01 |
| 9 | Match screen split vertically; layout data-driven via JSON | 2026-12-01 |
| 10 | One codebase and package for all devices; fenix7 first, then the target list | 2026-12-01 |
| 11 | v1 targets: fenix 7, epix 2, fenix 8 families (confirmed) | 2026-12-01 |
| 12 | Buttons: UP = US, START = THEM, BACK = undo, long-press UP or DOWN = pause menu | 2026-12-01 |
| 13 | Live heart rate shown on the match screen (and recorded) | 2026-12-01 |
| 14 | Buttons changed: UP = US, DOWN = THEM, START = stop/pause menu (native flow), BACK = undo, long-press UP = pause menu. Replaces #12. | 2026-12-02 |
| 15 | Summary screen follows the native stop flow: START → Save / Back to match / Discard menu; BACK = back to match (undo winning point); no single key saves or discards | 2026-12-02 |
| 16 | v1 targets narrowed to fēnix 7 + tactix Delta (`fenix6xpro`, no touch, CIQ 3.4); `minApiLevel` lowered to 3.4.0; epix 2 / fenix 8 deferred. Replaces #11. | 2026-12-02 |
| 17 | Start screen added; logo (ball recolored to `AAFF00`, pre-reduced to the 64-color palette) also used as the 40 px app icon | 2026-12-02 |

## Open Questions

None. The spec is ready for approval.
