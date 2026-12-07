# Task List: Easy Padel

Plan: [plan.md](plan.md) · Spec: [SPEC.md](../SPEC.md)

Definition of Done (every task): `make test` passes, `make build` has 0 warnings at `-l 3`, no geometry is hard-coded in views, and changes are left uncommitted for the user (no commits).

---

## Phase 1: Foundation

### - [x] T1: Project scaffold, toolchain and test runner

**Description:** Create the Connect IQ project skeleton so that a "hello" app builds, runs in the fenix7 simulator, and a trivial `(:test)` passes through `make test`. This proves the whole toolchain before any real code exists.

**Acceptance criteria:**
- [x] `manifest.xml`: `watch-app`, product `fenix7`, min API 5.0, permissions `Fit`, `FitContributor`, `Sensor` (no `Positioning`)
- [x] `Makefile` targets `build`, `run`, `test`, `package`, `key` with `DEVICE ?= fenix7`. `make test` starts the simulator if needed.
- [x] `make key` creates `developer_key.der` (git-ignored), and `make run` shows the app in the simulator

**Verification:**
- [x] `make key && make build && make test` → 1 test passed
- [ ] Manual: `make run` shows the placeholder screen on fenix7 *(left for the user to eyeball)*

**Dependencies:** None
**Files:** `manifest.xml`, `monkey.jungle`, `Makefile`, `source/EasyPadelApp.mc`, `test/SmokeTest.mc` (+ `resources/strings/strings.xml`, launcher icon)
**Scope:** S

---

### - [x] T2: ScoreEngine: points, games, deuce modes, undo (TDD)

**Description:** Write failing tests first, then implement `MatchConfig`, `MatchState` and `ScoreEngine` for points and games within a single set: 0/15/30/40, Advantage (default) and Golden point modes, and undo. Games accumulate without set logic for now.

**Acceptance criteria:**
- [x] `MatchConfig` defaults to Advantage + Full set. Tested.
- [x] Tests cover: points progression; AD → deuce → AD → game; golden point at 40–40; undo of one point; undo across a game boundary; undo at 0–0 is a no-op
- [x] `source/model/` imports nothing but `Toybox.Lang` (checked by `grep`)

**Verification:**
- [x] `make test` (all ScoreEngine tests pass; they were red before implementation)
- [x] `grep -rE "WatchUi|Graphics|ActivityRecording|FitContributor" source/model` → empty

**Dependencies:** T1
**Files:** `source/model/MatchConfig.mc`, `source/model/MatchState.mc`, `source/model/ScoreEngine.mc`, `test/ScoreEngineTest.mc`
**Scope:** M

---

### - [x] T3: Bare match screen, scoring with buttons

**Description:** A minimal `MatchView` and `MatchDelegate` that render the current state as plain text (points and games for US and THEM), wired as UP = US, START = THEM, BACK = undo (later changed: DOWN = THEM, START = pause menu, see SPEC decision 14). Add `ScoreFormatter` for the point labels (`0/15/30/40/AD`). The layout is temporary and gets replaced in T7.

**Acceptance criteria:**
- [ ] UP awards US a point, DOWN awards THEM a point, BACK undoes. BACK at 0–0 doesn't exit the app.
- [x] `ScoreFormatter` is unit-tested (`0, 15, 30, 40, AD`)

**Verification:**
- [x] `make test && make build`
- [ ] Manual: in `make run`, score a deuce game in both directions and undo it

**Dependencies:** T2
**Files:** `source/view/MatchView.mc`, `source/view/MatchDelegate.mc`, `source/model/ScoreFormatter.mc`, `test/ScoreFormatterTest.mc`, `source/EasyPadelApp.mc`
**Scope:** S–M

### Checkpoint A: after T1–T3
- [ ] All tests pass, the build is clean
- [ ] A game can be scored and undone in the simulator using only buttons
- [ ] **Human review before Phase 2**

---

## Phase 2: Match screen

### - [x] T4: Sets, tiebreak, super tiebreak, match end (TDD)

**Description:** Extend the engine with set logic (6 games with a 2-game lead, 7–5), a tiebreak at 6–6 to 7 (win by 2), best of 3, the deciding set (Full set or Super tiebreak to 10, win by 2), and a finished state that ignores further points. Extend `ScoreFormatter` with tiebreak labels and the `score` string (`6-4 3-6 7-5`, ≤ 32 chars).

**Acceptance criteria:**
- [x] Tests for every set and match row of the Scoring Rules table, including 8–6 in a tiebreak and 11–9 in a super tiebreak
- [x] Points after the match ends are ignored; undo from the finished state returns to play
- [x] The view shows completed set scores and a TB/STB marker (still the bare layout)

**Verification:**
- [x] `make test && make build`
- [ ] Manual: script a 7–6 set in the simulator and confirm the tiebreak display

**Dependencies:** T3
**Files:** `source/model/MatchState.mc`, `source/model/ScoreEngine.mc`, `source/model/ScoreFormatter.mc`, `test/ScoreEngineTest.mc`, `test/ScoreFormatterTest.mc`
**Scope:** M

---

### - [x] T5: Serve rules (TDD) and serve indicator

**Description:** Add `server` to `MatchState` and `firstServer` to `MatchConfig` (temporarily hard-coded to US until T9). Implement the serve rules: alternate every game across sets; in tiebreaks A, BB, AA…; after a tiebreak, the team that received first in it serves the next set; the super tiebreak works the same way. Show a ● next to the serving team.

**Acceptance criteria:**
- [x] Tests for every row of the Serve Rules table, starting from both US and THEM
- [x] Undo restores the server (tested across game and tiebreak boundaries)
- [ ] The ● indicator follows the server in the simulator

**Verification:**
- [x] `make test && make build`
- [ ] Manual: play through a tiebreak in the simulator and check the serve dot pattern

**Dependencies:** T4
**Files:** `source/model/MatchState.mc`, `source/model/MatchConfig.mc`, `test/ScoreEngineTest.mc`, `source/view/MatchView.mc`
**Scope:** S–M

---

### - [x] T6: MatchClock and the info rows: time of day, elapsed time, heart rate

**Description:** Implement `MatchClock` (start, pause, resume, elapsed, with `now` injected), then add the time of day (respecting the 12/24h setting), elapsed time in H:MM:SS, `● REC`/`PAUSED`, and `♥ bpm`/`♥ --` to the view. A single 1 Hz `Timer` refreshes the screen. Enable the HR sensor.

**Acceptance criteria:**
- [x] `MatchClock` tests: elapsed excludes pauses; H:MM:SS past 1 h; pause and resume twice
- [ ] Time of day changes within 1 s of the minute boundary; the 12/24h toggle in the simulator is respected
- [ ] HR shows the simulator's simulated HR, and `--` when no sensor data is available

**Verification:**
- [x] `make test && make build`
- [ ] Manual: simulator *Settings › Time format* toggle; *Simulation › Activity data* for HR; watch the elapsed time tick

**Dependencies:** T3
**Files:** `source/model/MatchClock.mc`, `test/MatchClockTest.mc`, `source/view/MatchView.mc`, `source/EasyPadelApp.mc`
**Scope:** M

---

### - [x] T7: Data-driven vertical-split layout and touch zones

**Description:** Replace the bare layout with the spec's vertical split (US on the left, THEM on the right, a divider, the clock on top, elapsed time and status below), driven entirely by `resources/layouts/match_layout.json` through `MatchLayout.mc`. Touch: tapping the left or right half scores for that column's team, following `sides` and `split.orientation`.

**Acceptance criteria:**
- [x] `MatchView.mc` contains no numeric coordinates; all geometry comes from `MatchLayout`
- [x] `MatchLayout` tests: the default JSON parses; `teamAt(x, y)` returns the correct team for each half, including with `sides` swapped and with a horizontal orientation
- [ ] Changing `clock.y` in the JSON moves the clock with no code change (spec criterion 7)

**Verification:**
- [x] `make test && make build`
- [x] `grep -nE "[^a-zA-Z_][0-9]{2,}" source/view/MatchView.mc` shows no layout literals
- [ ] Manual: screenshot on fenix7, touch both halves, swap `sides`, rebuild, and touch again

**Dependencies:** T5, T6
**Files:** `resources/layouts/match_layout.json`, `resources/layouts/layouts.xml` (jsonData declaration), `source/view/MatchLayout.mc`, `source/view/MatchView.mc`, `source/view/MatchDelegate.mc`, `test/MatchLayoutTest.mc`
**Scope:** M (6 files, but the JSON and XML are tiny)

---

### - [x] T8: Long-press menu, pause menu and haptics

**Description:** A long-press of UP opens the pause menu without awarding a point (A6: score on release only for short presses). START also opens the pause menu (native stop flow). The pause menu offers Resume / End match & save / Discard, and pauses `MatchClock` while it's open. Vibrate on each point, with a distinct pattern for a game or set win, respecting the vibration setting.

**Acceptance criteria:**
- [ ] Long-press UP → menu, and the score is unchanged. Short-press UP → point. Verified in the simulator.
- [ ] Elapsed time is frozen while the pause menu is open and resumes correctly
- [ ] BACK never exits the app during a match; exit is only via End or Discard (End/Discard are placeholders until T10)

**Verification:**
- [x] `make test && make build`
- [ ] Manual: 10 long-presses in a row on UP in the simulator → 0 points awarded

**Dependencies:** T7
**Files:** `source/view/MatchDelegate.mc`, `source/view/PauseMenu.mc`, `resources/menus/pause.xml`, `resources/strings/strings.xml`
**Scope:** M

### Checkpoint B: after T4–T8
- [ ] All tests pass, the build is clean
- [ ] Full matches scored in the simulator for each of the 4 rule combinations (Advantage or Golden point × Full set or Super tiebreak)
- [ ] **Human review of the screen design (simulator screenshots) before Phase 3**

---

## Phase 3: Setup, recording, persistence

### - [x] T9: Setup menu and first-server menu, with remembered config

**Description:** The app opens on a setup menu (`Start ▶`, `Deuce: Advantage`, `3rd set: Full set`). Selecting Start leads to "Who serves first?" (US / THEM), which starts the match. The config is saved to `Application.Storage` and pre-selected next time. Fresh-install defaults are Advantage + Full set.

**Acceptance criteria:**
- [ ] A fresh install starts with Advantage + Full set; Start → server → match works with no other changes (criterion 2)
- [ ] Changed settings persist across app restarts; there is no default first server
- [ ] The chosen first server drives T5's serve logic

**Verification:**
- [x] `make test && make build`
- [ ] Manual: simulator *File › Reset app data*, launch, then check the defaults; change them, relaunch, and check they were kept

**Dependencies:** T8
**Files:** `source/view/SetupMenu.mc`, `source/view/ServerMenu.mc`, `resources/menus/setup.xml`, `resources/strings/strings.xml`, `source/EasyPadelApp.mc`
**Scope:** M

---

### - [x] T10: Activity recording (Padel) and summary screen

**Description:** `SessionRecorder` wraps `ActivityRecording`: it starts a `SPORT_RACKET` / `SUB_SPORT_PADEL` session when the match starts, pauses and resumes with the pause menu, and saves or discards. When the match ends, show a summary (winner, set scores, duration) with Save / Discard. Wire the pause menu's End and Discard.

**Acceptance criteria:**
- [ ] The saved FIT session is sport 64 / sub-sport 85 with an HR record
- [ ] The FIT duration matches the displayed elapsed time within 2 s (criterion 8, first part)
- [ ] Discard leaves no activity behind

**Verification:**
- [x] `make build`
- [ ] Manual: simulator *File › Save FIT session*, then inspect it with `fit-graph.jar` (in the SDK) or the FIT SDK `FitCSVTool` and check sport, sub-sport, HR and duration

**Dependencies:** T9
**Files:** `source/platform/SessionRecorder.mc`, `source/view/SummaryView.mc`, `source/view/SummaryDelegate.mc`, `source/view/PauseMenu.mc`, `resources/strings/strings.xml`
**Scope:** M

---

### - [x] T11: Final score in FIT developer fields

**Description:** Add session-level `FitContributor` fields `score` (string ≤ 32), `sets_us`, `sets_them` and `result` (WIN / LOSS / UNFINISHED), with labels in `fitcontributions.xml`, written just before the session is saved.

**Acceptance criteria:**
- [ ] All 4 fields are present with correct values in the saved FIT file, for a won match, a lost match and a match ended early
- [x] `ScoreFormatter` test: the longest possible score string is ≤ 32 chars

**Verification:**
- [x] `make test && make build`
- [ ] Manual: inspect the FIT developer fields as in T10

**Dependencies:** T10
**Files:** `source/platform/SessionRecorder.mc`, `resources/fit/fitcontributions.xml`, `resources/strings/strings.xml`, `test/ScoreFormatterTest.mc`
**Scope:** S

---

### - [x] T12: Persist the match and resume after leaving the app

**Description:** `MatchStore` saves `config`, `pointWinners` and the clock timestamps after every point and every pause or resume (A3). On launch, if an unfinished match exists, offer "Resume match?" (Yes / New match). Resuming replays the points, restores the clock (the time the app was closed counts as paused), and starts a new recording session (see the plan's open question 1).

**Acceptance criteria:**
- [x] `MatchStore` round-trip test: serialize, deserialize, replay → identical `MatchState`, including the server
- [ ] Leaving mid-match and relaunching restores the exact score, server and elapsed time (criterion 9)
- [ ] Finishing or discarding a match clears the stored match

**Verification:**
- [x] `make test && make build`
- [ ] Manual: score into a tiebreak, kill the app in the simulator, relaunch, choose Resume, and compare

**Dependencies:** T11
**Files:** `source/platform/MatchStore.mc`, `test/MatchStoreTest.mc`, `source/EasyPadelApp.mc`, `source/view/MatchDelegate.mc`, `resources/strings/strings.xml`
**Scope:** M

### Checkpoint C: v1 on fenix7
- [ ] Spec success criteria 1–9 verified in the simulator
- [ ] Sideloaded onto a physical fenix 7; one full match scored; the activity appears in Garmin Connect as Padel with HR (criterion 10); long-press UP checked on the real device
- [ ] **Human review before Phase 4**

---

## Phase 4: Docs and multi-device

### - [x] T13: docs/LAYOUT.md and README

**Description:** Write `docs/LAYOUT.md`, covering every JSON key, the override mechanism, the common-changes table and a fenix7 screenshot. Write a `README.md` covering setup (SDK path, `make key`), the make targets, sideloading and controls.

**Acceptance criteria:**
- [x] Every key in `match_layout.json` is documented; a developer can swap sides following only the doc
- [x] The README commands work as written on a clean checkout (verified on a copy without `bin/` and keys: `make key`, `make build`, `make package`)

**Verification:**
- [x] Manual: follow the README from a fresh clone into a temp directory; follow LAYOUT.md to swap sides (builds; tap zones covered by `swappedSidesSwapTouchZones`)
- [ ] fenix7 screenshot in `docs/img/fenix7.png`: needs the user (no screen capture permission here); the doc has an annotated diagram meanwhile

**Dependencies:** T7 (can run in parallel with Phase 3)
**Files:** `docs/LAYOUT.md`, `docs/img/fenix7.png`, `README.md`
**Scope:** S

---

### - [ ] T14: Add tactix Delta (`fenix6xpro`)

**Description:** (Rescoped 2026-12-02, SPEC decision 16: only the tactix Delta for now; epix 2 / fenix 8 deferred.) The tactix Delta uses the `fenix6xpro` device profile: 280×280 MIP, buttons only (no touch), Connect IQ 3.4. Add it to the manifest, lower `minApiLevel` to 3.4.0, keep builds per device, and check the layout at 280×280. Add a `resources-round-280x280/` override only if something looks off.

**Acceptance criteria:**
- [x] `fenix6xpro` in `manifest.xml`, `minApiLevel` 3.4.0; every API used exists in the 3.4 device API (checked against `fenix6xpro.api.debug.xml`, incl. `SUB_SPORT_PADEL`)
- [x] `make build DEVICE=fenix6xpro` and `make package` build with 0 warnings
- [x] `make test` passes on both `fenix6xpro` and `fenix7` (89/89)
- [x] Build output is per device (`bin/<device>/`), so switching `DEVICE` never reuses another watch's build
- [ ] Layout checked by eye at 280×280 in the simulator (`make run DEVICE=fenix6xpro`); override added only if needed
- [ ] On a real tactix Delta: buttons (incl. hold UP → menu), a full match, activity shows as Padel with HR in Garmin Connect

**Dependencies:** T13
**Files:** `manifest.xml`, `Makefile`, `README.md`, `SPEC.md`, `resources-round-280x280/layouts/*` (only if needed)
**Scope:** S

### - [x] T15: App icon and start screen

**Description:** User's logo as the 40 px launcher icon and on a start screen (dark green, "Easy Padel" above, logo centered, "ml2stjnvc" below, white text). Version B chosen: ball recolored to `AAFF00` so the 64-color screens show it exactly.

**Acceptance criteria:**
- [x] Launcher icon 40×40, start-screen logo 130 px (260 screens) and 140 px (280 screens, `resources-round-280x280/`), all pre-reduced to the palette, transparent outside the ball, `dithering="none"`
- [x] Start screen shows 1.5 s or until any button/tap, then Resume or Setup; positions and colors from the layout (`splash*` keys, documented in LAYOUT.md)
- [x] Builds with 0 warnings on `fenix7` and `fenix6xpro`; all tests pass
- [ ] Checked by eye in the simulator on both watches, and the icon in the watch's app list on a device

**Files:** `resources/drawables/*`, `resources-round-280x280/drawables/*`, `source/view/SplashView.mc`, `source/EasyPadelApp.mc`, `source/view/MatchLayout.mc`, `resources/layouts/match_layout.json`, `resources/strings/strings.xml`, docs

### Checkpoint D: done
- [ ] All 11 spec success criteria met
- [x] `.iq` package builds for all targets (`fenix7`, `fenix6xpro`; 0 warnings)
- [ ] **Final human review**
