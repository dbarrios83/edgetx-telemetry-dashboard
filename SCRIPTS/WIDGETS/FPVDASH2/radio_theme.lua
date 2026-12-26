-- Colours taken from the radio's EdgeTX theme. The theme sets the style;
-- text and warning colours are chosen here, because many themes would make
-- them too faint to read.

local M = {}

local LIGHT = { ok = 0x007A4D, warn = 0xB54500, bad = 0xA8001C } -- for light panels
local DARK = { ok = 0x3CCB7F, warn = 0xFF8C28, bad = 0xFF6464 }
local READABLE = 4.5 -- contrast that normal text needs (WCAG AA)

local function split(rgb)
  return math.floor(rgb / 65536), math.floor(rgb / 256) % 256, rgb % 256
end

local function linear(part)
  part = part / 255
  return part <= 0.04 and part / 12.92 or ((part + 0.055) / 1.055) ^ 2.4
end

local function brightness(rgb)
  local r, g, b = split(rgb)
  return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
end

function M.contrast(a, b)
  a, b = brightness(a), brightness(b)
  return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05)
end

-- share 0 is all a, 1 is all b.
local function mix(a, b, share)
  local r1, g1, b1 = split(a)
  local r2, g2, b2 = split(b)
  local function part(x, y) return math.floor(x + (y - x) * share + 0.5) end
  return part(r1, r2) * 65536 + part(g1, g2) * 256 + part(b1, b2)
end

local function blackOrWhite(back)
  return M.contrast(0xFFFFFF, back) > M.contrast(0x000000, back) and 0xFFFFFF or 0x000000
end

local function readable(color, back, limit)
  return M.contrast(color, back) >= limit
end

-- EdgeTX gives the 16 bits of a colour above 16 bits of flags.
local function read(flag)
  local value = flag and lcd.getColor and lcd.getColor(flag)
  if not value then return nil end
  if value < 0 then value = value + 4294967296 end
  local bits = math.floor(value / 65536)
  local r, g, b = math.floor(bits / 2048), math.floor(bits / 32) % 64, bits % 32
  return math.floor(r * 255 / 31 + 0.5) * 65536 + math.floor(g * 255 / 63 + 0.5) * 256 + math.floor(b * 255 / 31 + 0.5)
end

-- The five theme colours in use, or nil when EdgeTX doesn't give them.
function M.read()
  local t = { bar = read(COLOR_THEME_SECONDARY1), line = read(COLOR_THEME_SECONDARY2), page = read(COLOR_THEME_SECONDARY3),
    panel = read(COLOR_THEME_PRIMARY2), focus = read(COLOR_THEME_FOCUS) }
  if not (t.bar and t.line and t.page and t.panel and t.focus) then return nil end
  t.key = string.format("%d %d %d %d %d", t.bar, t.line, t.page, t.panel, t.focus)
  return t
end

function M.colors(t)
  local text = blackOrWhite(t.panel)
  local levels = text == 0 and LIGHT or DARK
  -- Move the panel away from the text until every level colour is clear.
  local panel, goal = t.panel, text == 0 and 0xFFFFFF or 0x000000
  for step = 1, 10 do
    if readable(levels.ok, panel, READABLE) and readable(levels.warn, panel, READABLE) and readable(levels.bad, panel, READABLE) then break end
    panel = mix(t.panel, goal, step / 10)
  end

  local caption = mix(text, panel, 0.25)
  local line = readable(t.line, panel, 1.4) and t.line or mix(text, panel, 0.6)
  return {
    canvas = t.page, panel = panel, border = line, well = panel, grid = line, track = mix(text, panel, 0.8),
    text = text, caption = readable(caption, panel, READABLE) and caption or text,
    ok = levels.ok, warn = levels.warn, bad = levels.bad, none = mix(text, panel, 0.45),
    accent = readable(t.focus, panel, 2) and t.focus or text,
    bar = t.bar, ink = blackOrWhite(t.bar), ground = panel,
  }
end

return M
