# Match screen layout

Everything you see on the start screen, the match screen and the end-of-match screen is positioned by one data file:

```
resources/layouts/match_layout.json
```

The drawing code (`source/view/SplashView.mc`, `source/view/MatchView.mc`, `source/view/SummaryView.mc`) contains no coordinates, fonts or colors. Change the JSON, rebuild, and the screen changes. You don't need to touch Monkey C.

```sh
make run            # rebuilds and opens the app in the simulator (fenix7)
```

## How positions work

- Every position and size is a **fraction of the screen**, from `0.0` to `1.0`, so one file fits any round screen.
  - `y`: fraction of the screen **height**, measured from the top. `0.5` is the middle.
  - `x`: fraction of the screen **width**, measured from the left.
  - Sizes of dots, gaps and spacing are fractions of the **width**, except the label underline, which uses the **height**.
- Text is centered on its position, both horizontally and vertically.
- The screen is split into two team areas. With the default **vertical** split, each team's label, points and set scores are centered in that team's column. Their horizontal position comes from the split, so their `x` is ignored. Only `y` matters.
- **Every key is optional.** A missing or misspelled value falls back to a built-in default (see [Fallbacks](#fallbacks)), so a bad edit makes the screen look wrong but never crashes the app.

```
          ┌──────────── 12:41 ────────────┐  clock.y        0.11
          │              TB               │  marker.y       0.195
          │     US  ●    │     THEM       │  label.y        0.26   (● = serve, serve.*)
          │     ‾‾       │     ‾‾‾‾       │  label.underline*
          │              │                │  split.start    0.23 … split.end 0.58
          │     40       │      15        │  points.y       0.46
          │              │                │
          │            SETS               │  setsLabel (y is computed, see below)
          │      ───────────────────      │  setsDivider.y  0.68
          │    6  2      │     4  1       │  sets.y         0.74
          │           0:47:12             │  elapsed.y      0.84
          └───────── ● REC  HR 142 ───────┘  status.y       0.925
                       left column ← split.divider 0.5 → right column
```

## Key reference

### Split and sides

| Key | Default | Meaning |
|---|---|---|
| `split.orientation` | `"vertical"` | `"vertical"`: two columns, left and right. `"horizontal"`: two bands, top and bottom. Any other value counts as vertical. |
| `split.divider` | `0.5` | Where the screen is split. It's an x fraction for a vertical split and a y fraction for a horizontal one. Touch zones use the same line. |
| `split.start` | `0.23` | Where the divider line starts. It's a y fraction for a vertical split and an x fraction for a horizontal one. In a horizontal split it's also the top edge of the top team's band. |
| `split.end` | `0.58` | Where the divider line ends, and the bottom edge of the bottom band in a horizontal split. It also sets where the SETS label sits (see `setsLabel`). |
| `sides.left` | `"US"` | Team drawn on the left (or top) side: `"US"` or `"THEM"`. |
| `sides.right` | `"THEM"` | Team drawn on the right (or bottom) side. Must be the other team. |

Tapping a team's half of the screen gives that team a point, and the tap zones always follow `sides` and `split`. The buttons don't move: UP always scores for US and DOWN for THEM.

### Top of the screen

| Key | Default | Meaning |
|---|---|---|
| `clock.y`, `clock.font` | `0.11`, `small` | Time of day. It follows the watch's 12/24-hour setting. |
| `marker.y`, `marker.font` | `0.195`, `xtiny` | `TB` during a tiebreak, `STB` during a super tiebreak, empty otherwise. |

### Team areas (drawn once per team)

| Key | Default | Meaning |
|---|---|---|
| `label.y`, `label.font` | `0.26`, `xtiny` | Team name (`US` / `THEM`, from `resources/strings/strings.xml`). |
| `label.x` | `0.14` | Used only with a horizontal split. |
| `label.underlineGap` | `0.004` | Space between the bottom of the label text and the underline (fraction of height). |
| `label.underlineThickness` | `0.008` | Underline thickness (fraction of height, drawn at least 1 px). The underline is as wide as the label. |
| `serve.placement` | `"inner"` | Side of the label the serve ball is drawn on. `"inner"` means towards the divider (right of the left team, left of the right team). `"outer"` means away from it. |
| `serve.gap` | `0.035` | Space between the label and the ball (fraction of width). |
| `serve.radius` | `0.022` | Ball radius (fraction of width). |
| `points.y`, `points.font` | `0.46`, `numberHot` | Current game score: `0 15 30 40`, tiebreak points, or `AD`. |
| `points.textFont` | `large` | Font used when the score isn't all digits (`AD`). The `number*` fonts only contain digits, so without this `AD` falls back to `points.font` and won't draw. |
| `points.x` | `0.42` | Used only with a horizontal split. |

### Sets

| Key | Default | Meaning |
|---|---|---|
| `setsLabel.font` | `xtiny` | The centered `SETS` heading. It has no `y`: it is placed **halfway between `split.end` and `setsDivider.y`**, so the space above and below it is always equal. To move it, move one of those two. |
| `setsDivider.y` | `0.68` | Thin horizontal line under the heading. |
| `setsDivider.start`, `setsDivider.end` | `0.25`, `0.75` | Left and right ends of that line (x fractions). |
| `sets.y`, `sets.font` | `0.74`, `tiny` | Games won in each set: finished sets first, then the current set. In a vertical split the row is centered in the team's column. |
| `sets.spacing` | `0.08` | Distance between the centers of neighbouring set numbers (fraction of width). |
| `sets.x` | `0.82` | Used only with a horizontal split: the x of the first number. |

### Bottom of the screen

| Key | Default | Meaning |
|---|---|---|
| `elapsed.y`, `elapsed.font` | `0.84`, `small` | Match time (H:MM:SS). It's drawn in the `paused` color while the match is paused. |
| `status.y`, `status.font` | `0.925`, `xtiny` | `REC  HR 142` or `PAUSED  HR 142`. HR shows `--` without a reading. |
| `status.dotGap` | `0.03` | Space between the red recording dot and the text (fraction of width). |
| `status.dotRadius` | `0.014` | Recording dot radius (fraction of width). The dot is hidden while paused. |

### End-of-match screen

Each line is centered horizontally and has only `y` and `font`.

| Key | Default | Shows |
|---|---|---|
| `summaryTitle` | `0.24`, `medium` | `You won` / `You lost` / `Match ended` (in the `label` color) |
| `summaryScore` | `0.40`, `medium` | Set scores, e.g. `6-4 3-6 7-5` (in the `sets` color) |
| `summaryDuration` | `0.54`, `small` | Match time |
| `summaryHintSave` | `0.72`, `xtiny` | `START: save / discard` |
| `summaryHintOther` | `0.80`, `xtiny` | `BACK: back to match` |

### Start screen

Shown for 1.5 s when the app opens, or until any button or tap. Everything is centered horizontally.

| Key | Default | Shows |
|---|---|---|
| `splashTitle` | `0.17`, `medium` | `Easy Padel` (the app name, `AppName` in `strings.xml`) |
| `splashLogo.y` | `0.50` | Center of the logo. The logo is an image, not text, so it has no font. Its size comes from the image file: 130 px in `resources/drawables/splash_logo.png`, and 140 px for 280×280 screens in `resources-round-280x280/drawables/splash_logo.png`. |
| `splashAuthor` | `0.84`, `small` | `ml2stjnvc` (`SplashAuthor` in `strings.xml`) |

The display time is `Splash.SHOW_MS` in `SplashView.mc`.

### Colors

Write colors as `RRGGBB` hex strings without `#` or `0x`, e.g. `"FF884D"`. Watches with a 64-color display (MIP, such as the fenix 7) show the nearest color they have, so test subtle shades in the simulator.

| Key | Default | Used for |
|---|---|---|
| `bg` | `000000` | Background |
| `fg` | `FFFFFF` | Clock, marker, points, elapsed time, status, summary duration |
| `divider` | `555555` | Vertical divider and the horizontal sets line |
| `label` | `FF884D` | `US` / `THEM` and the summary title |
| `underline` | `FF884D` | Line under `US` / `THEM` |
| `serve` | `FFFF00` | Serve ball |
| `setsLabel` | `FFFFFF` | `SETS` heading |
| `sets` | `AAFFAA` | Set numbers and the summary score |
| `paused` | `AAAAAA` | Elapsed time and status while paused, and the summary hints |
| `rec` | `FF0000` | Recording dot |
| `splashBg` | `005500` | Start screen background (dark green) |
| `splashText` | `FFFFFF` | Start screen text |

### Fonts

`font` and `textFont` take one of these names. Each maps to the watch's built-in `Graphics.FONT_*` font, so the actual pixel size differs between watches.

| Name | Built-in font | Note |
|---|---|---|
| `xtiny`, `tiny`, `small`, `medium`, `large` | `FONT_XTINY` … `FONT_LARGE` | Letters and digits |
| `numberMild`, `numberMedium`, `numberHot`, `numberThaiHot` | `FONT_NUMBER_*` | **Digits only**, from smallest to largest |

An unknown font name falls back to `small`.

## Common changes

| I want to… | Change |
|---|---|
| Put THEM on the left | Swap the values: `"sides": { "left": "THEM", "right": "US" }`. The tap zones follow. |
| Make the game score bigger or smaller | `points.font`, e.g. `numberThaiHot` (bigger) or `numberMedium` (smaller) |
| Move the score up or down | `points.y` |
| Add space between the underline and the score | Increase `points.y`, or decrease `label.y` |
| Put the serve ball on the outside of the names | `"serve": { "placement": "outer", … }` |
| Make the set numbers further apart | `sets.spacing` |
| Move the sets section | `setsDivider.y` and `sets.y` together. The `SETS` heading follows automatically. |
| Make the divider shorter or longer | `split.start` / `split.end` (this also moves the `SETS` heading) |
| Change the team name color | `colors.label` and `colors.underline` |
| Change the team names themselves | `TeamUs` / `TeamThem` in `resources/strings/strings.xml` (not in the layout) |
| Use a top/bottom split | `split.orientation: "horizontal"`, then set `split.divider` (a y fraction) and the `x` of `label`, `points` and `sets`. The defaults are tuned for the vertical split, so expect to adjust values. |

### Walkthrough: swap sides

1. Open `resources/layouts/match_layout.json`.
2. Change `"sides": { "left": "US", "right": "THEM" }` to `"sides": { "left": "THEM", "right": "US" }`.
3. Run `make run` and start a match.
4. Check that THEM is drawn on the left, and that tapping the left half gives THEM a point. The buttons don't change: UP still scores for US and DOWN for THEM.

## Layout for one screen size

The default file is tuned for 260×260 (fenix 7). To change the layout for one resolution only, add a qualified resource folder at the project root. The build picks it up automatically for every watch with that screen.

1. Create the folder, e.g. for 454×454 screens:
   ```sh
   mkdir -p resources-round-454x454/layouts
   ```
2. Copy **both** files into it. The override needs the `layouts.xml` declaration as well as the JSON; without it the JSON is silently ignored.
   ```sh
   cp resources/layouts/layouts.xml resources/layouts/match_layout.json resources-round-454x454/layouts/
   ```
3. Edit `resources-round-454x454/layouts/match_layout.json`. It **replaces** the default file entirely and is not merged with it, so keep every key you need. Missing keys get the built-in fallbacks below, not the values from the default file.
4. Preview with a watch of that size: `make run DEVICE=<device id>`. The device id must be listed in `manifest.xml` and the device downloaded in the SDK Manager.

Folder names follow `resources-round-<width>x<height>`. Screen sizes for the supported watches are 240, 260, 280, 390, 416 and 454 pixels. A folder named after one device id (e.g. `resources-fenix7s`) also works when only one model needs a change.

## Fallbacks

If a key is missing or has the wrong type:

| Kind | Falls back to |
|---|---|
| Position (`y`, `x`) | `0.5` (screen center) |
| Sizes and the split values | Built-in defaults in `MatchLayout.mc` (`DEFAULT_VALUES`). These are close to the table values above, but not always identical. |
| `font` | `small` |
| `textFont` | The element's `font` |
| Color | The defaults in the Colors table |
| `split.orientation` | Vertical |
| `serve.placement` | Inner |
| `sides.left` / `sides.right` | `US` / `THEM` |

`sides.left` and `sides.right` must name different teams. If both say the same team, the screen still draws, but tapping either half scores for that team.
