-- FPVDASH 2.0: telemetry dashboard built with EdgeTX's LVGL objects.
--
-- Shows values and changes no setting. The only thing it sends is a "who
-- are you" to the ELRS module, about once a second until it answers, to
-- know its version.

local PARTS = { "header", "battery", "link", "sticks", "strips" }
local STICK_SOURCES = { "rud", "ele", "thr", "ail" }

local modules

-- EdgeTX runs this file for every installed widget, used or not, so the
-- rest is loaded only when the widget is placed on a screen.
local function loadModules(path)
  if modules then return modules end
  path = path or "/WIDGETS/FPVDASH2/"
  local function load(name, ...)
    local chunk, err = loadScript(path .. name .. ".lua")
    if not chunk then error("FPVDASH2: " .. name .. ": " .. tostring(err)) end
    return chunk(...)
  end
  local m = { ui = {} }
  m.layout = load("layout")
  m.theme = load("theme")
  m.radioTheme = load("radio_theme")
  m.demo = load("demo")
  m.live = load("live")
  m.elrs = load("telemetry/elrs")
  m.read = load("telemetry/read", load("telemetry/battery"))
  m.mgrs = load("mgrs")
  m.view = load("view")
  for i = 1, #PARTS do
    m.ui[i] = load("ui/" .. PARTS[i])
  end
  modules = m
  return m
end

-- Choice options count from 1: Auto, 1, 2, 3, 4. Anything else is Auto.
local function resolveStickMode(option)
  if type(option) == "number" and option >= 2 and option <= 5 then
    return option - 1
  end
  local mode = getStickMode and getStickMode()
  if type(mode) == "number" and mode >= 1 and mode <= 4 then return mode end
  return 2
end

local function readSticks(sticks)
  for i = 1, #STICK_SOURCES do
    local name = STICK_SOURCES[i]
    local value = getValue(name)
    sticks[name] = type(value) == "number" and value or 0
  end
end

local function updateView(widget)
  local m = modules
  readSticks(widget.sticks)
  widget.stickMode = resolveStickMode(widget.options.stickMode)
  local time = getTime()
  local data
  if widget.demoState then
    m.live.track(widget.live, time)
    data = m.demo.get(widget.demoState, time)
  else
    data = m.live.get(widget.live, time)
  end
  m.view.update(widget.view, data, widget.sticks, widget.stickMode)
  m.view.updateGps(widget.view, m.mgrs)
end

-- CPU is the share of EdgeTX's Lua limit used by the previous frame.
local function updatePerf(widget)
  local p = widget.perf
  p.frames = p.frames + 1
  p.peak = math.max(p.peak, getUsage())
  local now = getTime()
  local elapsed = now - p.since
  if elapsed >= 100 then
    p.text = string.format("CPU %d%%  %d fps  %d KB", p.peak,
      math.floor(p.frames * 100 / elapsed + 0.5), math.floor(collectgarbage("count")))
    p.frames, p.peak, p.since = 0, 0, now
  end
end

local function create(zone, options, path)
  loadModules(path)
  return {
    zone = zone,
    options = options,
    view = modules.view.create(),
    live = modules.live.create(modules),
    sticks = {},
    perf = { text = "", frames = 0, peak = 0, since = getTime() },
  }
end

-- Builds the screen once. After this only the functions inside the
-- objects (text, color, pos...) are called, so nothing is rebuilt per frame.
local function update(widget, options)
  local m = modules
  widget.options = options
  -- Off is 1. Anything unexpected counts as Off: made-up values must
  -- never show by accident.
  local demo = type(options.demoState) == "number" and options.demoState - 1 or 0
  widget.demoState = demo >= 1 and demo <= #m.demo.STATES and demo or nil
  widget.view.degrees = options.gpsFormat ~= 2
  local palette = options.colors == m.theme.RADIO and m.radioTheme.read() or nil
  widget.radioKey = palette and palette.key
  widget.theme = m.theme.create(options.colors, options.textSize, options.transpLvl, palette and m.radioTheme.colors(palette))
  widget.layout = m.layout.compute(widget.zone.w, widget.zone.h)

  lvgl.clear()
  if not widget.layout then
    lvgl.build(m.layout.unsupported(widget.zone, widget.theme))
    return
  end

  updateView(widget)
  local objects = m.theme.background(widget.theme, widget.layout.screen)
  local ctx = {
    draw = m.theme,
    theme = widget.theme,
    view = widget.view,
    clock = m.live.clock,
    demo = widget.demoState ~= nil,
    perf = options.showPerf == 1 and widget.perf or nil,
  }
  for i = 1, #PARTS do
    m.ui[i].build(objects, widget.layout, ctx)
  end
  lvgl.build(objects)
end

-- True when the radio got another theme since the screen was built. Looked
-- at once a second.
local function radioThemeChanged(widget)
  local now = getTime()
  if not widget.radioKey or now < (widget.nextThemeCheck or 0) then return false end
  widget.nextThemeCheck = now + 100
  local palette = modules.radioTheme.read()
  return palette ~= nil and palette.key ~= widget.radioKey
end

local function refresh(widget)
  if radioThemeChanged(widget) then update(widget, widget.options) end
  if not widget.layout then return end
  updateView(widget)
  if widget.options.showPerf == 1 then updatePerf(widget) end
end

-- EdgeTX before 2.11 has no LVGL for widgets. It also doesn't know choice
-- options: reading them there can crash the radio, so it gets none.
if not lvgl then
  return {
    name = "FPVDASH 2",
    options = {},
    create = function(zone) return { zone = zone } end,
    update = function() end,
    refresh = function(widget)
      lcd.drawFilledRectangle(0, 0, widget.zone.w, widget.zone.h, BLACK)
      lcd.drawText(4, 4, "FPVDASH 2", SMLSIZE + WHITE)
      lcd.drawText(4, 24, "needs EdgeTX 2.12 or later", SMLSIZE + WHITE)
    end,
  }
end

-- EdgeTX calls this while the widget isn't on the screen.
local function background(widget)
  modules.live.track(widget.live, getTime())
end

return {
  name = "FPVDASH 2",
  options = {
    { "colors", CHOICE or COMBO, 3, { "Light", "Dark blue", "Black and gold", "White and gold", "EdgeTX theme" } },
    { "textSize", CHOICE or COMBO, 2, { "Large", "Medium", "Small" } },
    { "transpLvl", CHOICE or COMBO, 1, { "Off", "1", "2", "3" } },
    { "stickMode", CHOICE or COMBO, 1, { "Auto", "1", "2", "3", "4" } },
    { "gpsFormat", CHOICE or COMBO, 1, { "Degrees and minutes", "Military" } },
    { "showPerf", BOOL, 0 },
    { "demoState", CHOICE or COMBO, 1, { "Off", "Normal", "Warning", "No telemetry", "Long names", "No GPS" } },
  },
  create = create,
  update = update,
  refresh = refresh,
  background = background,
  useLvgl = true,
}
