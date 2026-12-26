-- The radio's and the quad's real values, in the same shape as demo.lua.
-- A missing value is nil, so view.lua shows "--" for it.

local M = {}

local MONTHS = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }
local RADIO_VOLTAGE = { "tx-voltage", "tx voltage", "TxBt", "TXBAT", "A1" }

function M.clock(day, month, hour, min)
  return string.format("%d %s  %02d:%02d", day, MONTHS[month] or "---", hour, min)
end

local function readClock()
  local now = getDateTime and getDateTime()
  if not now then return "-- ---  --:--" end
  return M.clock(now.day, now.mon, now.hour, now.min)
end

local function readModelName()
  local info = model and model.getInfo and model.getInfo()
  local name = info and info.name
  return type(name) == "string" and name ~= "" and name or "MODEL"
end

local function readRadioVoltage()
  for i = 1, #RADIO_VOLTAGE do
    local value = getValue(RADIO_VOLTAGE[i])
    if type(value) == "number" and value >= 0 then return value end
  end
end

-- Some radios run on one cell, most on two. The range is in the radio's settings.
local function hasOneCell()
  local settings = getGeneralSettings and getGeneralSettings()
  local full = settings and settings.battMax
  return type(full) == "number" and full > 0 and full < 5
end

local function readEdgeTxVersion()
  if not getVersion then return nil end
  local _, _, major, minor, revision = getVersion()
  return major and string.format("%d.%d.%d", major, minor, revision)
end

-- 0 dBm means the antenna reported nothing.
local function bestRssi(a, b)
  if a == 0 then a = nil end
  if b == 0 then b = nil end
  if a and b then return math.max(a, b) end
  return a or b
end

-- modules: read and elrs. One of these per widget: the cell count and
-- the sensors found must not be shared.
function M.create(modules)
  return {
    read = modules.read,
    elrs = modules.elrs,
    session = modules.read.init(),
    elrsState = modules.elrs.init(),
    data = { timers = {}, edgetx = readEdgeTxVersion() },
  }
end

-- Only follows the connection, so that another quad or pack is noticed while
-- the values aren't shown. Leaves the ELRS module alone: its answers may be
-- for another script, such as the ELRS tool.
function M.track(live, time)
  live.read.snapshot(live.session, live.elrs.getMajorVersion(live.elrsState), time)
end

function M.get(live, time)
  local data, elrs = live.data, live.elrsState
  live.elrs.update(elrs)

  -- These change slowly, so once a second is enough.
  if not live.nextSlow or time >= live.nextSlow then
    live.nextSlow = time + 100
    data.model, data.clock, data.radioV = readModelName(), readClock(), readRadioVoltage()
    data.radioOneCell = hasOneCell()
    data.elrs = elrs.versionMajor
      and string.format("%d.%d.%d", elrs.versionMajor, elrs.versionMinor, elrs.versionRevision) or nil
  end

  local s = live.read.snapshot(live.session, live.elrs.getMajorVersion(elrs), time)
  local has = s.available
  data.connected = s.connected
  data.packV = has.battery and s.battery or nil
  data.cells, data.cellV = s.batteryCells, s.batteryCellVoltage
  data.lq = has.linkQuality and s.linkQuality or nil
  data.rssi = bestRssi(has.rssi1 and s.rssi1 or has.rssi and s.rssi or nil, has.rssi2 and s.rssi2 or nil)
  data.rate = has.packetRate and s.packetRate or nil
  data.power = has.txPower and s.txPower or nil
  data.current = has.current and s.current or nil
  data.used = has.capacity and s.capacity or nil
  data.mode = has.flightMode and s.flightMode or nil
  data.snr = has.rsnr and s.rsnr or nil
  data.downlink = has.downlink and s.downlink or nil
  data.gps, data.lat, data.lon = s.gps, s.lat, s.lon
  data.sats = has.satellites and s.satellites or nil

  for i = 1, 3 do
    local value = getValue("timer" .. i)
    data.timers[i] = type(value) == "number" and value or nil
  end
  return data
end

return M
