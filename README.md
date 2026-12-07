# Easy Padel

A Garmin watch app that keeps score in padel. It shows the score, who serves, the match time, the time of day and your heart rate. Each match is saved as a **Padel** activity in Garmin Connect, with the final score included.

Supported watches: **fēnix 7** and **tactix Delta**.

## Using the app

1. Open **Easy Padel**. After the start screen (1.5 s, or press any button), the setup menu shows the rules (your last choice is remembered):
   - **Deuce**: Advantage (default) or Golden point
   - **3rd set**: Full set (default) or Super tiebreak (to 10)
2. Choose **Start**, then **Who serves first?** (US / THEM). The match, timer and activity recording start.

### Buttons during a match

| Button | Action |
|---|---|
| **UP** | Point to US |
| **DOWN** | Point to THEM |
| **BACK** | Undo the last point (you can undo back to 0–0) |
| **START** | Stop: pauses and opens the menu (Resume / End match / Discard) |
| **Hold UP** | Opens the same menu (no point is given) |
| **Tap** the left or right half | Point to that team (fēnix 7 only; the tactix Delta has no touchscreen) |

The watch vibrates on every point, with distinct patterns for winning a game, a set and the match (if vibration is on).

### When the match ends

The result, set scores and duration appear.

- **START** opens a menu: **Save** / **Back to match** / **Discard** (asks to confirm).
- **BACK** returns to the match and removes the winning point, in case it was a mistake.

If the app is closed mid-match, it offers to **Resume** the next time it opens. The score, server and match time are restored. The match is then saved as two activities, one before closing and one after.

## Development

### One-time setup (macOS)

1. Install the [Connect IQ SDK Manager](https://developer.garmin.com/connect-iq/sdk/). In it:
   - download the latest SDK and click **Use this SDK**;
   - under **Devices**, download **fēnix 7** (and every other watch you want to test).

   The Makefile finds the active SDK through `~/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg`, so no `PATH` changes are needed. To use another SDK, run `make build CIQ_SDK=/path/to/sdk`.
2. Create your developer signing key. It's created once and git-ignored. **Keep it**: Store updates must be signed with the same key.
   ```sh
   make key
   ```

### Commands

| Command | What it does |
|---|---|
| `make build` | Compiles `bin/fenix7/EasyPadel.prg`, with strict type checking and warnings shown |
| `make run` | Builds, starts the simulator if needed, and opens the app in it |
| `make test` | Runs all unit tests in the simulator. Exits non-zero if any test fails. |
| `make package` | Builds `bin/EasyPadel.iq` for every watch in `manifest.xml` (for the Connect IQ Store) |
| `make clean` | Deletes `bin/` |

Add `DEVICE=<id>` to build, run or test on another watch, e.g. `make run DEVICE=fenix6xpro`; the result goes to `bin/<id>/`. The watch must be listed in `manifest.xml` and downloaded in the SDK Manager.

| Watch | `DEVICE` |
|---|---|
| fēnix 7 (default) | `fenix7` |
| tactix Delta (Sapphire, Solar, Solar Ballistics) | `fenix6xpro` |

`make test` stops any `make run` session still attached to the simulator, because the simulator can only run one app at a time.

### Trying things in the simulator

- **Taps**: click on the watch screen.
- **Buttons**: click the buttons drawn around the watch.
- **Heart rate**: the simulator's *Simulation* menu can feed sensor data (or play back a FIT file).
- **Activity file**: after saving a match, *File › Save FIT session* exports the recorded activity so you can inspect it.

### Installing on your watch (sideloading)

1. Build for your watch: `make build` (fenix 7) or `make build DEVICE=fenix6xpro` (tactix Delta).
2. Connect the watch by USB. On macOS, Garmin watches appear over MTP, so use an app such as [OpenMTP](https://openmtp.ganeshrvel.com/) to browse them.
3. Copy `bin/<device>/EasyPadel.prg` (e.g. `bin/fenix7/EasyPadel.prg`) into the watch's `GARMIN/APPS/` folder.
4. Disconnect. The app appears in the watch's activity/app list.

To update, copy the new `.prg` over the old one. To remove the app, delete the file.

## Project layout

```
source/model/      score rules, serve, clock, formatting: pure logic, unit-tested
source/platform/   storage, activity recording, the running match session
source/view/       screens, menus and button/tap handling
source/EasyPadelApp.mc   entry point
resources/         strings, menus, layout data, FIT field definitions, icon and start-screen logo
resources-round-280x280/   larger start-screen logo for 280x280 screens (tactix Delta)
test/              unit tests (Toybox.Test)
docs/LAYOUT.md     how to change the match screen layout
SPEC.md            what the app does and why (rules, screens, decisions)
tasks/             implementation plan and task list
```

### Changing the screen layout

All positions, fonts and colors are in `resources/layouts/match_layout.json`. You can, for example, move the score, swap which side US is on, or change a color without touching code. See **[docs/LAYOUT.md](docs/LAYOUT.md)** for every key.

### Score in the activity file

Each saved activity gets four extra fields in its FIT file:

| Field | Example |
|---|---|
| `score` | `6-4 3-6 7-5` |
| `sets_us` | `2` |
| `sets_them` | `1` |
| `result` | `WIN` / `LOSS` / `UNFINISHED` |
