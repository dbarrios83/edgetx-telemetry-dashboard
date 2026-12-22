-- Panel positions for the three supported screens. Geometry only.

local M = {}

-- Header heights match the EdgeTX logo, which EdgeTX draws in the top
-- left corner on top of the widget.
local SCREENS = {
  ["480x272"] = { header = 45, top = 88, sticks = 80, strip = 22, gap = 3, margin = 4, pad = 8 },
  ["480x320"] = { header = 45, top = 102, sticks = 90, strip = 34, gap = 3, margin = 4, pad = 8 },
  ["800x480"] = { header = 62, top = 166, sticks = 150, strip = 44, gap = 3, margin = 6, pad = 14 },
}

local BATTERY_SHARE = 0.37

local function rect(x, y, w, h)
  return { x = x, y = y, w = w, h = h }
end

-- Returns nil when the widget doesn't have a whole supported screen.
function M.compute(w, h)
  local s = SCREENS[w .. "x" .. h]
  if not s then return nil end

  local x, inner = s.margin, w - 2 * s.margin
  local batteryW = math.floor(inner * BATTERY_SHARE)
  local topY = s.header + s.gap
  local sticksY = topY + s.top + s.gap
  local strip1Y = sticksY + s.sticks + s.gap
  local strip2Y = strip1Y + s.strip + s.gap

  return {
    pad = s.pad,
    logoW = s.header,
    screen = rect(0, 0, w, h),
    header = rect(0, 0, w, s.header),
    battery = rect(x, topY, batteryW, s.top),
    link = rect(x + batteryW + s.gap, topY, inner - batteryW - s.gap, s.top),
    sticks = rect(x, sticksY, inner, s.sticks),
    strip1 = rect(x, strip1Y, inner, s.strip),
    strip2 = rect(x, strip2Y, inner, s.strip),
  }
end

function M.unsupported(zone, theme)
  return {
    { type = "rectangle", x = 0, y = 0, w = zone.w, h = zone.h, filled = true, color = theme.colors.canvas },
    { type = "label", x = 4, y = 4, w = math.max(zone.w - 8, 1), h = math.max(zone.h - 8, 1),
      font = theme.fonts.small.flag, color = theme.colors.text,
      text = "FPVDASH 2 demo: use App Mode (480x272, 480x320 or 800x480)" },
  }
end

return M
