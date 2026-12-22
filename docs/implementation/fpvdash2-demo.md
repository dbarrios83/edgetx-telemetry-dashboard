# FPVDASH 2 demo

A look at a possible FPVDASH 2.0, built with EdgeTX's LVGL objects. It lives in `SCRIPTS/WIDGETS/FPVDASH2/`, apart from the current widget, and is not in the release zip.

**All values are made up**, and the screen always says DEMO. Only the sticks are real: they follow the radio's gimbals. It reads no telemetry, sends nothing and changes no setting.

## Options

| Option | Values |
|---|---|
| `demoState` | Normal, Warning, No telemetry, Long names, No GPS |
| `stickMode` | Auto (the radio's setting), 1-4 |
| `showPerf` | Shows CPU, frames per second and Lua memory in the header, in place of the versions |
| `gpsFormat` | Degrees and minutes (default), or Military (MGRS) |
| `colors` | Light (default) or Dark blue |
| `textSize` | Large, Medium (default: small names, large values) or Small |

It needs App Mode on 480x272, 480x320 or 800x480. Anywhere else it shows a message.

## How it works

`update()` builds the screen once. Each frame, `view.lua` turns the data into texts and colours, and EdgeTX calls the small functions inside the objects to pick up changes. The colour limits are the ones the current widget draws with. The ring is empty at 3.3 V per cell and full at 4.2 V.

The main screen leaves out what isn't needed in flight: stick percentages and the stick mode. They are meant for a later details page.

## GPS

Satellites and position show beside the sticks, and disappear on a quad without GPS. EdgeTX's Lua numbers are 32-bit floats, so the position is cut to what they can carry: a 10 metre square in MGRS, 0.01 minute (about 18 metres) in degrees and minutes.

`mgrs.lua` was compared with the `mgrs` Python library at 400 points around the world. Run in the EdgeTX simulator, 382 were identical and 18 were one 10 metre step off. With desktop Lua all 400 were identical.

The position is visible in any photo or video of the radio.

## Measured in the simulator

EdgeTX 2.12.2 simulator, sticks moving all the time, 2026-12-22.

| | Result |
|---|---|
| CPU | 5% of EdgeTX's Lua limit per frame, all three sizes |
| Frames per second | 20 |
| Lua memory, this demo | 75 KB |
| Lua memory, current widget | 132 KB, including telemetry reading, which the demo doesn't have |

- CPU is `getUsage()`: Lua instructions for `refresh()` plus all the functions inside the objects. It doesn't include the time EdgeTX takes to draw.
- Memory is `collectgarbage("count")` after a full collection, 60 frames after start, minus the value before `create()`. It doesn't include the memory EdgeTX uses for the LVGL objects.
- The memory `showPerf` displays is for all installed widgets together.

Not tested: a real radio, and EdgeTX versions other than 2.12.2.
