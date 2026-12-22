-- Made-up data. A missing value is nil, exactly like a missing sensor.

local M = {}

local NORMAL = {
  model = "Demo Quad", radioV = 7.9, clock = "22 Dec  14:05",
  connected = true,
  cellV = 3.85, cells = 4, packV = 15.4,
  lq = 98, rssi = -72, rate = 250, power = 100,
  current = 12.3, used = 640, gps = true, sats = 12, mode = "ACRO", snr = 8,
  timers = { 151, 62, 0 },
  elrs = "3.5.3", edgetx = "2.12.2",
}

-- Battery and satellites amber, link red, so both colours are on screen.
local WARNING = {
  model = "Demo Quad", radioV = 7.2, clock = "22 Dec  14:05",
  connected = true,
  cellV = 3.58, cells = 4, packV = 14.3,
  lq = 45, rssi = -104, rate = 250, power = 500,
  current = 38.6, used = 1180, gps = true, sats = 6, mode = "ANGL", snr = -6,
  timers = { 284, 195, 0 },
  elrs = "3.5.3", edgetx = "2.12.2",
}

local NO_TELEMETRY = {
  model = "Demo Quad", radioV = 7.9, clock = "22 Dec  14:05",
  connected = false,
  timers = { 0, 0, 0 },
  edgetx = "2.12.2",
}

local LONG = {
  model = "Long Range Explorer 7 inch with GPS and a very long name", radioV = 8.4, clock = "30 Sep  23:58",
  connected = true,
  cellV = 4.2, cells = 12, packV = 50.4,
  lq = 100, rssi = -108, rate = 1000, power = 1000,
  current = 148.8, used = 10450, gps = true, sats = 28, mode = "Freestyle1", snr = -12,
  timers = { 5999, 5999, 5999 },
  elrs = "3.5.10", edgetx = "2.12.10",
}

local STATES = { NORMAL, WARNING, NO_TELEMETRY, LONG }
M.STATES = STATES

local running = {}

-- Timer 1 counts up so something other than the sticks moves too.
function M.get(state, time)
  local data = STATES[state] or NORMAL
  if data ~= NORMAL and data ~= WARNING then return data end
  local copy = running[data]
  if not copy then
    copy = { timers = { 0, data.timers[2], data.timers[3] } }
    for k, v in pairs(data) do
      if k ~= "timers" then copy[k] = v end
    end
    running[data] = copy
  end
  copy.timers[1] = data.timers[1] + math.floor(time / 100) % 600
  return copy
end

return M
