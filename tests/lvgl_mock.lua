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

-- Height, width per letter (from "CONNECTED") and per digit, from the 2.12.2 simulator.
local FONTS = {
  [480] = { [1] = { 12, 5.7, 5 }, [2] = { 17, 8.3, 7 }, [3] = { 20, 10.3, 9 }, [4] = { 29, 15.6, 14 }, [5] = { 40, 20.8, 18 } },
  [800] = { [1] = { 17, 7.9, 7 }, [2] = { 23, 11.6, 10 }, [3] = { 27, 14.2, 13 }, [4] = { 42, 21.6, 19 }, [5] = { 55, 28.4, 25 } },
}

local GLOBALS = { "lvgl", "lcd", "TINSIZE", "SMLSIZE", "BOLD", "MIDSIZE", "DBLSIZE", "LEFT", "CENTER", "RIGHT",
  "BOOL", "CHOICE", "getValue", "getTime", "getStickMode", "getUsage", "loadScript" }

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
  text = text:gsub("°", "'")
  local _, digits = text:gsub("%d", "")
  local _, thin = text:gsub("[%.:' ]", "")
  return math.ceil(digits * f[3] + thin * f[3] * 0.6 + (#text - digits - thin) * f[2]), f[1]
end

-- Starts the widget and runs fn(app). Options: w, h, state, stickMode
-- (option value), radioMode, sticks.
function M.run(paths, o, fn)
  local saved = {}
  for _, name in ipairs(GLOBALS) do saved[name] = _G[name] end
  M.fonts = FONTS[o.w == 800 and 800 or 480]
  M.objects, M.sources, M.time = nil, {}, 0
  local sticks = o.sticks or {}
  local function set(name, value) _G[name] = value end

  set("lvgl", { clear = function() M.objects = nil end, build = build })
  set("lcd", { RGB = function(rgb) return rgb end, sizeText = M.textSize })
  for i, name in ipairs({ "TINSIZE", "SMLSIZE", "BOLD", "MIDSIZE", "DBLSIZE" }) do set(name, i) end
  set("LEFT", 0) set("CENTER", 1) set("RIGHT", 2) set("BOOL", 1) set("CHOICE", 2)
  set("getValue", function(name) M.sources[name] = true return sticks[name] or 0 end)
  set("getTime", function() return M.time end)
  set("getStickMode", function() return o.radioMode or 2 end)
  set("getUsage", function() return 10 end)
  set("loadScript", loadfile)

  local ok, err = pcall(function()
    local root = paths.ROOT_DIR .. "SCRIPTS/WIDGETS/FPVDASH2/"
    local widget = assert(loadfile(root .. "main.lua"))()
    local options = { demoState = o.state or 1, stickMode = o.stickMode or 1, showPerf = o.showPerf or 0,
      gpsFormat = o.gpsFormat or 1 }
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
      local w, h = M.textSize(text, o.font)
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
