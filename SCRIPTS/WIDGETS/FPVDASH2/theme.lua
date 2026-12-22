-- Colours, fonts and the few shapes every panel shares.

local M = {}

-- In the order of the "colors" option.
local SCHEMES = {
  { -- Light
    canvas = 0xDCE4EA, panel = 0xFFFFFF, border = 0x9FB0BE, well = 0xEEF3F6, grid = 0x9FB0BE, track = 0xCBD6DE,
    text = 0x0B1620, caption = 0x3F5263, ok = 0x00796B, warn = 0xA85B00, bad = 0xA8001C, none = 0x647786,
  },
  { -- Dark blue
    canvas = 0x09131E, panel = 0x101C29, border = 0x263B4E, well = 0x0A1520, grid = 0x31495C, track = 0x304454,
    text = 0xEDF7FD, caption = 0xC3D3E0, ok = 0x2DD4BF, warn = 0xFFC21A, bad = 0xF26464, none = 0x687C8C,
  },
}

-- In the order of the "textSize" option: fonts for captions and values.
local TEXT_SIZES = {
  { caption = "small", value = "normal" }, -- Large
  { caption = "tiny", value = "normal" }, -- Medium
  { caption = "tiny", value = "small" }, -- Small
}

-- In the order of the "transpLvl" option. The panels stay less see-through
-- than the background, so values keep standing out.
local OPACITY = { { canvas = 255, panel = 255 }, { canvas = 190, panel = 235 }, { canvas = 130, panel = 215 }, { canvas = 80, panel = 195 } }

-- Anything but a known scheme number is light, and a known size medium.
function M.create(scheme, textSize, transparency)
  local colors = {}
  for name, rgb in pairs(SCHEMES[scheme] or SCHEMES[1]) do
    colors[name] = lcd.RGB(rgb)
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

function M.panel(out, theme, r)
  out[#out + 1] = { type = "rectangle", x = r.x, y = r.y, w = r.w, h = r.h, rounded = 6, filled = true, color = theme.colors.panel,
    opacity = theme.opacity.panel }
  out[#out + 1] = { type = "rectangle", x = r.x, y = r.y, w = r.w, h = r.h, rounded = 6, thickness = 1, color = theme.colors.border }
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
