# Implementation Plan: Easy Padel

Source of truth: [SPEC.md](../SPEC.md) (approved 2026-12-01). Detailed task cards: [todo.md](todo.md).

## Overview

A Connect IQ watch app (Monkey C, SDK 9.3.0) that scores a padel match, shows who's serving, the time of day, elapsed time and live heart rate, and records the match as a Racket › Padel activity with the final score in FIT developer fields. It's built and tested on `fenix7` first, then extended to the tactix Delta (`fenix6xpro`); epix 2 / fenix 8 are deferred (SPEC decision 16).

## Architecture Decisions

| # | Decision | Rationale |
|---|---|---|
| A1 | **Pure model layer** (`source/model/`): `MatchConfig`, `MatchState`, `ScoreEngine`, `MatchClock`, `ScoreFormatter`. No UI or platform imports. | Every scoring, serve and timing rule can be unit-tested in `Toybox.Test` without driving the UI. |
| A2 | **The engine keeps a stack of `MatchState` snapshots**; undo pops the stack. | Undo is correct for free across game, set and tiebreak boundaries, including the server. |
| A3 | **Persist the point sequence, not the states.** `MatchStore` saves `config` + `pointWinners: [0,1,1,0…]` + clock timestamps. Restoring replays the points through the engine. | Uses little storage (about 200 bytes for a long match, well within the `Application.Storage` limits), keeps no derived state that could go stale, and the engine stays the only place that knows the rules. |
| A4 | **`MatchClock` takes `now` as a parameter** (epoch seconds, from `Time.now()` in production). Elapsed = `now − start − pausedTotal`. | Deterministic tests, and the clock keeps working across app restarts (unlike `System.getTimer()`). On resume, the time the app was closed counts as paused. |
| A5 | **Layout comes from a `jsonData` resource** (`MatchLayout`), with values as fractions of the screen, and per-resolution overrides in `resources-round-WxH/`. | Required by the spec. The SDK's `JsonDataResources` sample confirms the mechanism on this SDK. |
| A6 | **The delegate handles raw keys** (`onKeyPressed` / `onKeyReleased`) for UP rather than `onPreviousPage`/`onSelect` only. | Needed to tell a short press of UP (point to US) from a long press (menu) without awarding a stray point. |
| A7 | **`SessionRecorder` is the only module that touches `ActivityRecording` and `FitContributor`.** | Keeps platform side effects in one place. The views and delegates call it through a small API: `start`, `pause`, `resume`, `finish(state)`, `discard`. |
| A8 | **One 1 Hz `Timer`** in `MatchView` drives the clock, elapsed time and heart rate redraws. Point inputs trigger an immediate `requestUpdate()`. | One timer, at the update rate the screen needs. |

### Dependency graph

```
Scaffold + toolchain (T1)
   │
   ├── ScoreEngine: points/games/undo (T2) ──┬── sets/tiebreak/match end (T4) ── serve rules (T5)
   │                                         │
   │        bare match screen + buttons (T3) ┘
   │                 │
   │                 ├── MatchClock + clock/elapsed/HR (T6)
   │                 ├── MatchLayout JSON + vertical split + touch (T7)
   │                 └── long-press / pause menu / haptics (T8)
   │                              │
   │        setup + server menus (T9) ── SessionRecorder + summary (T10) ── FIT score fields (T11)
   │                                                     │
   │                                       MatchStore persist/resume (T12)
   │
   └── docs/LAYOUT.md (T13) ── multi-device rollout (T14)
```

## Task List

### Phase 1: Foundation
- [x] T1: Project scaffold, toolchain and test runner (S)
- [x] T2: ScoreEngine: points, games, deuce modes, undo (TDD) (M)
- [x] T3: Bare match screen, scoring with buttons (S)

### Checkpoint A: a game can be scored in the simulator
- [ ] `make test` and `make build` are clean; games can be scored and undone with UP / DOWN / BACK

### Phase 2: Match screen
- [x] T4: Sets, tiebreak, super tiebreak, match end (TDD) (M)
- [x] T5: Serve rules (TDD) and serve indicator (S)
- [x] T6: MatchClock and the info rows: time of day, elapsed time, heart rate (M)
- [x] T7: Data-driven vertical-split layout and touch zones (M)
- [x] T8: Long-press menu, pause menu and haptics (M)

### Checkpoint B: a full match can be scored with the final UI
- [ ] A full match in each of the 4 rule combinations can be scored in the simulator; human review of the screen

### Phase 3: Setup, recording, persistence
- [x] T9: Setup menu and first-server menu, with remembered config (M)
- [x] T10: Activity recording (Padel) and summary screen (M)
- [x] T11: Final score in FIT developer fields (S)
- [x] T12: Persist the match and resume after leaving the app (M)

### Checkpoint C: v1 feature-complete on fenix7
- [ ] Spec success criteria 1–9 pass in the simulator; sideload to a real fenix 7 (criterion 10); human review

### Phase 4: Docs and multi-device
- [x] T13: docs/LAYOUT.md and README (S)
- [ ] T14: Add tactix Delta (`fenix6xpro`) (S)

### Checkpoint D: done
- [ ] All 11 spec success criteria are met; `.iq` package builds; ready for review

## Risks and Mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| Long-press UP also fires a short-press point | High | A6: score on release only when the press was shorter than the threshold. Test early in T8 in the simulator and again on the device at Checkpoint C. Fallback: START also opens the menu. |
| User has touch disabled during activities | Med | Buttons are the primary path (spec). Touch is only an extra. |
| `make test` requires the simulator to be running (CIQ tests run inside it) | Low | `make test` starts `connectiq` if it's not running and waits for it. |
| Activity recording is lost if the app is closed mid-match (a CIQ session can't outlive the app) | Med | T12 restores the score and clock, then starts a **new** recording session, so the match is split into two activities. See open question 1. |
| FIT string field length or behaviour on sideloaded builds | Low | Keep `score` ≤ 32 chars (unit-tested). Check the fields in the FIT file, not in Connect, as the spec notes. |
| Layout looks wrong on 390–454 px AMOLED screens | Low | Fraction-based layout. Per-resolution overrides are allowed. Visual pass per resolution in T14. |
| A device profile id is missing from SDK Manager | Low | T14 uses only the ids the SDK Manager lists, and reports any family member that's missing. |

## Parallelization

The work is mostly sequential, since everything depends on the engine contract. Once T3 is done, **T6, T7 and T8** touch mostly different files (`MatchClock`, `MatchLayout`, the delegate) and could run in parallel, but they all edit `MatchView.mc`, so running them one after another is simpler. T13 (docs) can be written alongside Phase 3.

## Open Questions

None. *(Resolved 2026-12-01: after an accidental exit, resuming restores the score and clock and starts a **new** recording session, so the match is split into two activities.)*
