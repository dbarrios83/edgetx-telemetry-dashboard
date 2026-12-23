# FPVDASH 2

The next FPVDASH, built with EdgeTX's LVGL objects. It lives in `SCRIPTS/WIDGETS/FPVDASH2/`, apart from the current widget, and has its own zip, `FPVDASH2-beta.zip`, which only beta releases carry (tags with a dash, such as `v2.0.0-beta.1`).

It shows real telemetry and changes no setting. The only thing it sends is the ELRS version request the current widget also sends, once a second until the module answers.

## Options

| Option | Values |
|---|---|
| `colors` | Light, Dark blue, Black and gold (default), White and gold, or EdgeTX theme |
| `textSize` | Large, Medium (default: small names, large values) or Small |
| `transpLvl` | How much of the wallpaper shows through: Off (default), 1, 2, 3 |
| `stickMode` | Auto (the radio's setting), 1-4 |
| `gpsFormat` | Degrees and minutes (default), or Military (MGRS) |
| `showPerf` | Shows CPU, frames per second and Lua memory in the header, in place of the versions |
| `demoState` | Off (default), or made-up values with a DEMO tag: Normal, Warning, No telemetry, Long names, No GPS |

It needs App Mode on 480x272, 480x320 or 800x480. Anywhere else it shows a message.

It needs EdgeTX 2.12 or later. Without `lvgl` (2.10) it offers no options and only shows a message: 2.10 reads the default of a choice option as text and can crash.

## How it works

`update()` builds the screen once. Each frame, `live.lua` collects the real values (`demo.lua` the made-up ones), `view.lua` turns them into texts and colours, and EdgeTX calls the small functions inside the objects to pick up changes. The colour limits are the ones the current widget draws with. The ring is empty at 3.3 V per cell and full at 4.2 V.

The main screen leaves out what isn't needed in flight: stick percentages and the stick mode. They are meant for a later details page.

## EdgeTX theme colours

`radio_theme.lua` takes the header, background, panel, line and stick dot colours from the radio's theme, and the widget rebuilds within a second when the theme changes. Text is black or white, whichever is clearer. Green, orange and red are always the widget's own, and the panel is moved towards white or black until they reach a contrast of 4.5.

## Telemetry

`telemetry/battery.lua` and `telemetry/elrs.lua` are copies of the current widget's files; a test fails if they stop being identical. `telemetry/read.lua` started as a copy, with these differences:

- A sensor that never arrived, or that EdgeTX marks as old, shows `--`. The current widget shows 0 or the last value.
- A pack voltage sensor that stops isn't replaced by one later in the list, which may measure the receiver's own supply, until the link is lost.
- The cells are counted again when another voltage sensor takes over, and after the link was lost for 10 seconds, also when the widget is hidden or in demo mode. After a shorter dropout the count stays: a drained 6S pack would be counted as 5S and look full. A pack changed within 10 seconds for one with fewer cells therefore looks emptier than it is.
- If the voltage sensor stays silent for 5 seconds after such a short dropout, it's taken to be another quad: the other voltage sensors are tried again, and the cells counted again.
- Sensor IDs are looked up again every 90 frames, because deleting and discovering the sensors changes them.
- `TRSS`, the downlink signal, isn't used as RSSI.
- The radio's own flight mode shows only when the model has no `FM` or `FMODE` sensor.
- Downlink quality (`TQly`) has its own place, and no longer stands in for link quality.
- The GPS position is read. Satellites and position show only while the connected quad sends them, not just because the model has the sensors.

The current widget's tests for these three files also run on the copies.

## GPS

Satellites and position show beside the sticks, and disappear on a quad without GPS. EdgeTX's Lua numbers are 32-bit floats, so the position is cut to what they can carry: a 10 metre square in MGRS, 0.01 minute (about 18 metres) in degrees and minutes.

`mgrs.lua` was compared with the `mgrs` Python library at 400 points around the world. Run in the EdgeTX simulator, 382 were identical and 18 were one 10 metre step off. With desktop Lua all 400 were identical.

The position is visible in any photo or video of the radio.

## Measured in the simulator

EdgeTX 2.12.2 simulator, telemetry on, sticks moving all the time, 2026-12-23.

| | Result |
|---|---|
| CPU | 12-14% of EdgeTX's Lua limit per frame |
| Frames per second | 20 |
| Lua memory, this widget | 124-128 KB, depending on the colours |
| Lua memory, current widget | 132 KB |

- CPU is `getUsage()`: Lua instructions for `refresh()` plus all the functions inside the objects. It doesn't include the time EdgeTX takes to draw.
- Memory is `collectgarbage("count")` after a full collection, 60 frames after start, minus the value before `create()`. It doesn't include the memory EdgeTX uses for the LVGL objects.
- The memory `showPerf` displays is for all installed widgets together.

It also works on a RadioMaster TX15 Max; speed was not measured there. It also runs in the 2.12.6 simulator, and in the 2.11.9 simulator at 480x272. Not tested: other radios and EdgeTX versions.
