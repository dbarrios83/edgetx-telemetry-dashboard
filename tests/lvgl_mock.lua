-- Runs the FPVDASH2 widget on a desktop. lvgl.build() keeps the objects
-- it is given and, like EdgeTX 2.12, refuses properties it doesn't know.

local M = {}

local COMMON = "type x y w h color opacity visible size pos "
local PROPERTIES = {
  label = COMMON .. "text font align",
  rectangle = COMMON .. "filled thickness rounded",
  circle = COMMON .. "filled thickness radius",
  arc = COMMON .. "thickness radius rounded startAngle endAngle bgStartAngle bgEndAngle bgColor bgOpacity",
  hline = COMMON .. "rounded dashGap dashWidth",
  vline = COMMON .. "rounded dashGap dashWidth",
}

local GLOBALS = { "lvgl", "lcd", "TINSIZE", "SMLSIZE", "BOLD", "MIDSIZE", "DBLSIZE", "LEFT", "CENTER", "RIGHT",
  "BOOL", "CHOICE", "getValue", "getTime", "getStickMode", "getUsage", "loadScript",
  "getFieldInfo", "getSourceValue", "getRSSI", "getDateTime", "model", "getVersion", "getFlightMode", "getGeneralSettings",
  "crossfireTelemetryPop", "crossfireTelemetryPush",
  "COLOR_THEME_PRIMARY2", "COLOR_THEME_SECONDARY1", "COLOR_THEME_SECONDARY2", "COLOR_THEME_SECONDARY3", "COLOR_THEME_FOCUS" }

local function build(objects)
  for i, object in ipairs(objects) do
    local allowed = PROPERTIES[object.type]
    if not allowed then error("unknown object type " .. tostring(object.type)) end
    for key in pairs(object) do
      if not (" " .. allowed .. " "):find(" " .. key .. " ", 1, true) then
        error("Invalid property '" .. key .. "' on object " .. i .. " (" .. object.type .. ")")
      end
    end
  end
  M.objects = objects
end

function M.textSize(text, font)
  local f = M.fonts[font]
  local tenths = 0
  for i = 1, #text do
    local byte = text:byte(i)
    if byte < 127 then
      tenths = tenths + f.w[byte - 31]
    elseif byte >= 192 then -- first byte of a longer character: the degree sign
      tenths = tenths + f.w[96]
    end
  end
  return math.ceil(tenths / 10), f.h
end

-- Starts the widget and runs fn(app). Options: w, h, state, stickMode
-- (option value), radioMode, sticks. state is a demo state, or "off" for
-- the real values, taken from o.radio: sensors, old (names that stopped
-- sending), flightMode (the radio's own), streaming, elrs (version numbers), model, timers, volts, fullVolts
-- (the radio's own battery when full).
-- radioTheme: the EdgeTX theme's colours by name.
function M.run(paths, o, fn)
  local saved = {}
  for _, name in ipairs(GLOBALS) do saved[name] = _G[name] end
  M.fonts = dofile(paths.TESTS_DIR .. "lvgl_fonts.lua")[o.w == 800 and 800 or 480]
  M.objects, M.sources, M.time = nil, {}, 0
  local sticks = o.sticks or {}
  local function set(name, value) _G[name] = value end

  set("lvgl", { clear = function() M.objects = nil end, build = build })
  set("lcd", { RGB = function(rgb) return rgb end, sizeText = M.textSize, getColor = function(flag)
    local rgb = M.radioTheme and M.radioTheme[flag]
    if not rgb then return nil end
    local r, g, b = math.floor(rgb / 65536), math.floor(rgb / 256) % 256, rgb % 256
    local bits = math.floor(r / 8) * 2048 + math.floor(g / 4) * 32 + math.floor(b / 8)
    local value = bits * 65536 + 32768 -- the flag EdgeTX adds
    return value >= 2147483648 and value - 4294967296 or value
  end })
  M.radioTheme = o.radioTheme
  for _, name in ipairs({ "PRIMARY2", "SECONDARY1", "SECONDARY2", "SECONDARY3", "FOCUS" }) do set("COLOR_THEME_" .. name, name) end
  for i, name in ipairs({ "TINSIZE", "SMLSIZE", "BOLD", "MIDSIZE", "DBLSIZE" }) do set(name, i) end
  set("LEFT", 0) set("CENTER", 1) set("RIGHT", 2) set("BOOL", 1) set("CHOICE", 2)
  local radio = o.radio or {}
  M.radio, M.sent = radio, {}
  local sensors = radio.sensors or {}
  set("getFieldInfo", function(name) return sensors[name] ~= nil and { id = name } or nil end)
  set("getValue", function(name)
    M.sources[name] = true
    if sensors[name] ~= nil then return radio.streaming ~= false and sensors[name] ~= "never" and sensors[name] or 0 end
    if name == "tx-voltage" then return radio.volts end
    if name:find("^timer") then return radio.timers and radio.timers[tonumber(name:sub(6))] or 0 end
    return sticks[name] or 0
  end)
  -- Like EdgeTX: nothing for a sensor that never arrived, and the last
  -- value with "not current" for one that stopped.
  set("getSourceValue", function(name)
    if sensors[name] == nil or sensors[name] == "never" then return end
    local current = not (radio.old and radio.old[name])
    return sensors[name], current, current
  end)
  set("getRSSI", function() return radio.streaming == false and 0 or 80 end)
  set("getDateTime", function() return { year = 2026, mon = 12, day = 22, hour = 14, min = 5, sec = 0 } end)
  set("model", { getInfo = function() return { name = radio.model or "" } end })
  set("getVersion", function() return "2.12.2", "tx15", 2, 12, 2, "EdgeTX" end)
  set("getFlightMode", function() return 0, radio.flightMode or "" end)
  set("crossfireTelemetryPop", function()
    if not radio.elrs then return end
    local e = radio.elrs
    return 0x29, { 0xEA, 0xEE, 0x54, 0x58, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, e[1], e[2], e[3] }
  end)
  set("crossfireTelemetryPush", function(command) M.sent[#M.sent + 1] = command return true end)
  set("getGeneralSettings", function() return { battMax = radio.fullVolts or 8.4 } end)
  set("getTime", function() return M.time end)
  set("getStickMode", function() return o.radioMode or 2 end)
  set("getUsage", function() return 10 end)
  set("loadScript", loadfile)

  local ok, err = pcall(function()
    local root = paths.ROOT_DIR .. "SCRIPTS/WIDGETS/FPVDASH2/"
    local widget = assert(loadfile(root .. "main.lua"))()
    local options = { demoState = o.state == "off" and 1 or (o.state or 1) + 1, transpLvl = o.transpLvl, stickMode = o.stickMode or 1, showPerf = o.showPerf or 0,
      gpsFormat = o.gpsFormat or 1, colors = o.colors, textSize = o.textSize }
    local app = { widget = widget, sticks = sticks, options = options }
    app.instance = widget.create({ x = 0, y = 0, w = o.w, h = o.h }, options, root)
    widget.update(app.instance, options)
    widget.refresh(app.instance)
    fn(app)
  end)
  for _, name in ipairs(GLOBALS) do _G[name] = saved[name] end
  if not ok then error(err, 0) end
end

local function value(v)
  if type(v) == "function" then return v() end
  return v
end

-- Labels as drawn now, with the space their text really takes.
function M.labels()
  local out = {}
  for _, o in ipairs(M.objects) do
    if o.type == "label" and (not o.visible or o.visible()) then
      local text = value(o.text)
      local w, h = M.textSize(text, value(o.font))
      local x, y = o.x, o.y
      if o.pos then x, y = o.pos() end
      if o.align == 1 then x = x + math.floor((o.w - w) / 2) elseif o.align == 2 then x = x + o.w - w end
      out[#out + 1] = { text = text, x = x, y = y, w = w, h = h, room = o.w, color = value(o.color) }
    end
  end
  return out
end

function M.find(kind)
  local out = {}
  for _, o in ipairs(M.objects) do
    if o.type == kind then out[#out + 1] = o end
  end
  return out
end

M.value = value
return M
