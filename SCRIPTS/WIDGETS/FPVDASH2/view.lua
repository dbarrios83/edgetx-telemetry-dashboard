-- Turns data into what the screen shows: texts, colour levels, positions.
-- The limits are the ones today's widget draws with.
--
-- A level is "ok", "warn", "bad" or "none" (no data).

local M = {}

local NO_DATA = "--"
local SEGMENTS = 12

-- Volts per cell at an empty and a full ring.
local CELL_EMPTY, CELL_FULL = 3.3, 4.2

local function round(n)
  return math.floor(n + 0.5)
end

local function level(value, ok, warn)
  if not value then return "none" end
  if value >= ok then return "ok" end
  if value >= warn then return "warn" end
  return "bad"
end

-- Today's cell limits exclude the limit itself: 3.70 V is already amber.
local function cellLevel(value)
  if not value then return "none" end
  if value > 3.7 then return "ok" end
  if value > 3.5 then return "warn" end
  return "bad"
end

local function whole(value, unit)
  if not value then return NO_DATA end
  return string.format("%d%s", round(value), unit)
end

local function signed(value, unit)
  if not value then return NO_DATA end
  return string.format("%s%d%s", value > 0 and "+" or "", round(value), unit)
end

local function decimal(value, format)
  return value and string.format(format, value) or NO_DATA
end

local function timer(seconds)
  if not seconds then return "--:--" end
  seconds = math.max(0, math.floor(seconds))
  return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function clamp(n, low, high)
  return math.max(low, math.min(high, n))
end

local function percent(raw)
  return round(clamp(raw / 1024, -1, 1) * 100)
end

-- Which axis each box shows depends on the stick mode.
function M.axes(mode)
  local ailRight = mode == 1 or mode == 2
  local eleRight = mode == 2 or mode == 4
  return ailRight and "rud" or "ail", eleRight and "thr" or "ele",
    ailRight and "ail" or "rud", eleRight and "ele" or "thr"
end

-- Degrees and minutes, to 0.01 minute (about 18 metres).
function M.degreesMinutes(value)
  if not value then return NO_DATA end
  local hundredths = round(math.abs(value) * 6000)
  local minutes = hundredths % 6000
  return string.format("%d°%02d.%02d'", math.floor(hundredths / 6000), math.floor(minutes / 100), minutes % 100)
end

-- Converts only when the position changes.
function M.updateGps(v, mgrs)
  if v.shownLat == v.lat and v.shownLon == v.lon and v.latText then return end
  v.shownLat, v.shownLon = v.lat, v.lon
  v.latName = v.lat and (v.lat < 0 and "LAT S" or "LAT N") or "LAT"
  v.lonName = v.lon and (v.lon < 0 and "LON W" or "LON E") or "LON"
  v.latText, v.lonText = M.degreesMinutes(v.lat), M.degreesMinutes(v.lon)
  local square, easting, northing = mgrs.convert(v.lat, v.lon)
  v.grid[1] = square or NO_DATA
  v.grid[2] = square and easting .. " " .. northing or NO_DATA
end

function M.create()
  return { grid = { NO_DATA, NO_DATA }, segmentCount = SEGMENTS, timers = {}, axis = {}, percent = {} }
end

function M.update(v, data, sticks, stickMode)
  local on = data.connected == true
  -- After the link is lost the last values are old, so show none of them.
  local t = on and data or {}

  v.model = data.model
  v.clock = data.clock
  v.radioV = decimal(data.radioV, "%.1fV")
  -- The limits are for a radio with two cells.
  local radioV = data.radioV and data.radioV * (data.radioOneCell and 2 or 1)
  v.radioLevel = level(radioV, 7.5, 7.1)
  v.radioFill = radioV and clamp((radioV - 6.6) / (8.4 - 6.6), 0, 1) or 0
  v.status = on and "CONNECTED" or "NO TELEMETRY"
  v.statusLevel = on and "ok" or "none"

  v.cellV = decimal(t.cellV, "%.2f")
  v.cellLevel = cellLevel(t.cellV)
  v.cellFill = t.cellV and clamp((t.cellV - CELL_EMPTY) / (CELL_FULL - CELL_EMPTY), 0, 1) or 0
  v.packV = decimal(t.packV, "%.1fV")
  v.cells = whole(t.cells, "S")

  v.lq = whole(t.lq, "%")
  v.lqLevel = level(t.lq, 80, 60)
  v.segments = t.lq and round(clamp(t.lq, 0, 100) * SEGMENTS / 100) or 0
  if t.lq and t.lq > 0 and v.segments == 0 then v.segments = 1 end
  v.rssi = whole(t.rssi, "dBm")
  v.rate = whole(t.rate, "Hz")
  v.power = whole(t.power, "mW")

  v.current = decimal(t.current, "%.1fA")
  v.used = whole(t.used, "mAh")
  -- Only a connected quad can be known to have no GPS.
  v.showGps = not on or t.gps == true
  v.sats, v.satsLevel = whole(t.sats, ""), level(t.sats, 8, 5)
  -- 0, 0 is what a GPS sends before it has a position.
  local fixed = t.lat and t.lon and (t.lat ~= 0 or t.lon ~= 0)
  v.lat, v.lon = fixed and t.lat or nil, fixed and t.lon or nil
  v.mode = t.mode or NO_DATA
  v.snr = signed(t.snr, "dB")
  v.downlink = whole(t.downlink, "%")

  for i = 1, 3 do
    v.timers[i] = timer(data.timers[i])
  end
  v.versions = "ELRS " .. (data.elrs or NO_DATA) .. "   EDGETX " .. (data.edgetx or NO_DATA)

  local axis = v.axis
  axis[1], axis[2], axis[3], axis[4] = M.axes(stickMode)
  for i = 1, 4 do
    v.percent[i] = percent(sticks[axis[i]])
  end
end

return M
