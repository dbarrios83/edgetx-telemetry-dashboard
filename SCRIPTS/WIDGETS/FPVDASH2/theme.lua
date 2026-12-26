-- Colours, fonts and the few shapes every panel shares.

local M = {}

-- In the order of the "colors" option. The gold ones add: "accent" and
-- "shine" for the stick dots, "glint" for the top edge of a panel, and
-- "ink" for text on the gold header, "ground" for what lies behind level
-- colours there. None of these mean a warning.
local SCHEMES = {
  { -- Light
    canvas = 0xDCE4EA, panel = 0xFFFFFF, border = 0x9FB0BE, well = 0xEEF3F6, grid = 0x9FB0BE, track = 0xCBD6DE,
    text = 0x0B1620, caption = 0x3F5263, ok = 0x00796B, warn = 0xA85B00, bad = 0xA8001C, none = 0x647786,
  },
  { -- Dark blue
    canvas = 0x09131E, panel = 0x101C29, border = 0x263B4E, well = 0x0A1520, grid = 0x31495C, track = 0x304454,
    text = 0xEDF7FD, caption = 0xC3D3E0, ok = 0x2DD4BF, warn = 0xFFC21A, bad = 0xF26464, none = 0x687C8C,
  },
  { -- Black and gold: the TX15 Max's carbon and gold
    canvas = 0x181818, panel = 0x292829, border = 0xD1AC7E, well = 0x181818, grid = 0x9C7A4E, track = 0x4A494A,
    text = 0xFFFBF5, caption = 0xEBC797, ok = 0x3CCB7F, warn = 0xFF8228, bad = 0xFF5D5D, none = 0x949294,
    accent = 0xD8B27A, shine = 0xFFF1D8, glint = 0xFCDEB0, ink = 0x101010, ground = 0x101010, gold = true,
  },
  { -- White and gold: white panels on the same carbon, for strong sun
    canvas = 0x181818, panel = 0xFFFFFF, border = 0xD1AC7E, well = 0xF7F3EF, grid = 0x845D31, track = 0xC6C3C6,
    text = 0x000000, caption = 0x393029, ok = 0x00693A, warn = 0xAD3C00, bad = 0xA8001C, none = 0x636163,
    accent = 0x9C6D31, shine = 0xFFF1D8, glint = 0xE6C18C, ink = 0x101010, ground = 0x101010, gold = true,
  },
}

-- What makes gold look like metal: bright, darker, then bright again. Each
-- stop is how far down the header it is, then red, green and blue.
local GOLD = { { 0, 252, 222, 176 }, { 0.3, 230, 193, 140 }, { 0.68, 184, 143, 92 }, { 0.8, 204, 166, 116 }, { 1, 235, 199, 151 } }

-- In the order of the "textSize" option: fonts for captions and values.
local TEXT_SIZES = {
  { caption = "small", value = "normal" }, -- Large
  { caption = "tiny", value = "normal" }, -- Medium
  { caption = "tiny", value = "small" }, -- Small
}

-- In the order of the "transpLvl" option. The panels stay less see-through
-- than the background, so values keep standing out.
local OPACITY = { { canvas = 255, panel = 255 }, { canvas = 190, panel = 235 }, { canvas = 130, panel = 215 }, { canvas = 80, panel = 195 } }

-- Number of the scheme that follows the radio's own theme.
M.RADIO = #SCHEMES + 1

-- Anything but a known scheme number is black and gold, and a known size medium.
-- radioColors: from radio_theme.lua, only for that scheme.
function M.create(scheme, textSize, transparency, radioColors)
  local colors = {}
  for name, rgb in pairs(radioColors or SCHEMES[scheme] or SCHEMES[3]) do
    colors[name] = type(rgb) == "number" and lcd.RGB(rgb) or rgb
  end

  local fonts = {}
  local flags = { tiny = TINSIZE, small = SMLSIZE, normal = 0, bold = BOLD, large = MIDSIZE, huge = DBLSIZE }
  for name, flag in pairs(flags) do
    local _, h = lcd.sizeText("0", flag)
    fonts[name] = { flag = flag, h = h }
  end

  local size = TEXT_SIZES[textSize] or TEXT_SIZES[2]
  fonts.caption, fonts.value = fonts[size.caption], fonts[size.value]

  return { colors = colors, fonts = fonts, opacity = OPACITY[transparency] or OPACITY[1] }
end

function M.background(theme, screen)
  return {
    { type = "rectangle", x = 0, y = 0, w = screen.w, h = screen.h, filled = true, color = theme.colors.canvas,
      opacity = theme.opacity.canvas },
  }
end

function M.goldAt(part)
  for i = 2, #GOLD do
    local a, b = GOLD[i - 1], GOLD[i]
    if part <= b[1] then
      local t = (part - a[1]) / (b[1] - a[1])
      local function mix(n) return math.floor(a[n] + (b[n] - a[n]) * t + 0.5) end
      return mix(2) * 65536 + mix(3) * 256 + mix(4)
    end
  end
end

-- EdgeTX has no gradients for Lua, so this is a stack of thin strips.
function M.goldBar(out, w, h)
  for y = 0, h - 1, 2 do
    out[#out + 1] = { type = "rectangle", x = 0, y = y, w = w, h = math.min(2, h - y), filled = true,
      color = lcd.RGB(M.goldAt(y / (h - 1))) }
  end
end

function M.panel(out, theme, r)
  out[#out + 1] = { type = "rectangle", x = r.x, y = r.y, w = r.w, h = r.h, rounded = 6, filled = true, color = theme.colors.panel,
    opacity = theme.opacity.panel }
  out[#out + 1] = { type = "rectangle", x = r.x, y = r.y, w = r.w, h = r.h, rounded = 6, thickness = 1, color = theme.colors.border }
  if theme.colors.glint then
    out[#out + 1] = { type = "hline", x = r.x + 6, y = r.y, w = r.w - 12, h = 1, color = theme.colors.glint }
  end
end

-- One line of text. `text` and `color` can be functions.
function M.label(out, font, x, y, w, text, color, align)
  out[#out + 1] = { type = "label", x = x, y = y, w = w, h = font.h, font = font.flag, text = text, color = color, align = align or LEFT }
  return out[#out]
end

-- Caption with its value underneath.
function M.metric(out, theme, x, y, w, caption, text, color, align)
  local top, bottom = theme.fonts.caption, theme.fonts.value
  return M.label(out, top, x, y, w, caption, theme.colors.caption, align),
    M.label(out, bottom, x, y + top.h, w, text, color or theme.colors.text, align)
end

function M.textWidth(font, text)
  return (lcd.sizeText(text, font.flag))
end

-- Shortens a name that doesn't fit. Never use it on a number: a number
-- with a digit missing looks right and is wrong.
function M.fitName(font, text, width)
  if M.textWidth(font, text) <= width then return text end
  for n = #text - 1, 1, -1 do
    local short = string.sub(text, 1, n) .. "..."
    if M.textWidth(font, short) <= width then return short end
  end
  return ""
end

return M
