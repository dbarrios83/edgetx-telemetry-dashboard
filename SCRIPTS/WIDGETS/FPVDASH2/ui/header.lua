-- Model name, link status, clock and radio battery.

local M = {}

function M.build(out, layout, ctx)
  local d, th, v = ctx.draw, ctx.theme, ctx.view
  local c, large, bold, value, small, tiny = th.colors, th.fonts.large, th.fonts.bold, th.fonts.value, th.fonts.small, th.fonts.tiny
  local r, pad = layout.header, layout.pad
  local ink, soft = c.ink or c.text, c.ink or c.caption
  if c.gold then
    d.goldBar(out, r.w, r.h)
  elseif c.bar then
    out[#out + 1] = { type = "rectangle", x = 0, y = 0, w = r.w, h = r.h, filled = true, color = c.bar }
  end

  local left = layout.logoW + pad
  local right = r.w - pad
  local row2 = r.h - value.h - 1
  local statusY = r.h - small.h - 1

  -- Room for the widest date, since the screen isn't rebuilt at midnight.
  local clockW = 0
  for month = 1, 12 do
    clockW = math.max(clockW, d.textWidth(value, ctx.clock(30, month, 0, 0)) + 4)
  end
  d.label(out, value, right - clockW, 1, clockW, function() return v.clock end, ink, RIGHT)

  local nameW = right - clockW - pad - left
  -- Large, or bold when the name is too long for that.
  local shown, short, font
  local function fit()
    if v.model ~= shown then
      shown = v.model
      font = d.textWidth(large, shown) <= nameW and large or bold
      short = d.fitName(font, shown, nameW)
    end
  end
  -- Can start up to 3 pixels above the screen: the font is empty there.
  local nameY = statusY + 1 - large.h
  local name = d.label(out, large, left, nameY, nameW, function() fit() return short end, ink)
  name.font = function() fit() return font.flag end
  name.pos = function() fit() return left, nameY + math.floor((large.h - font.h) / 2) end

  -- Radio battery: volts at the edge, drawn battery to its left.
  local voltsW = d.textWidth(value, "88.8V")
  local iconH = math.floor(value.h * 0.6)
  local iconW = iconH * 2
  local iconX = right - voltsW - 8 - iconW
  local iconY = row2 + math.floor((value.h - iconH) / 2)
  local levelColor = function() return c[v.radioLevel] end
  d.label(out, value, right - voltsW, row2, voltsW, function() return v.radioV end, ink, RIGHT)
  -- Level colours don't always stand out on a coloured header.
  if c.ground then
    out[#out + 1] = { type = "rectangle", x = iconX, y = iconY, w = iconW, h = iconH, filled = true, color = c.ground }
  end
  out[#out + 1] = { type = "rectangle", x = iconX, y = iconY, w = iconW, h = iconH, thickness = 1, color = soft }
  out[#out + 1] = { type = "rectangle", x = iconX + iconW, y = iconY + math.floor(iconH / 4), w = 2,
    h = iconH - 2 * math.floor(iconH / 4), filled = true, color = soft }
  out[#out + 1] = { type = "rectangle", x = iconX + 2, y = iconY + 2, w = iconW - 4, h = iconH - 4, filled = true,
    color = levelColor,
    size = function() return math.max(1, math.floor((iconW - 4) * v.radioFill)), iconH - 4 end }

  -- So nobody takes made-up values for real ones.
  local dotX = left
  if ctx.demo then
    local tag = "DEMO"
    local tagW = d.textWidth(small, tag) + 10
    out[#out + 1] = { type = "rectangle", x = left, y = statusY, w = tagW, h = small.h, rounded = 3, filled = true, color = c.warn }
    d.label(out, small, left + 5, statusY, tagW - 5, tag, c.panel)
    dotX = left + tagW + 8
  end

  local dotR = math.floor(small.h / 4)
  local dotY = statusY + math.floor(small.h / 2)
  dotX = dotX + dotR
  local statusX = dotX + dotR + 5
  local statusW = d.textWidth(small, "NO TELEMETRY") + 4
  if c.ground then
    out[#out + 1] = { type = "circle", x = dotX, y = dotY, radius = dotR + 2, filled = true, color = c.ground }
  end
  out[#out + 1] = { type = "circle", x = dotX, y = dotY, radius = dotR, filled = true,
    color = function() return c[v.statusLevel] end }
  d.label(out, small, statusX, statusY, statusW, function() return v.status end, ink)

  -- Versions, or the speed figures while showPerf is on.
  local x = statusX + statusW
  d.label(out, tiny, x, row2 + math.floor((value.h - tiny.h) / 2) + 1, iconX - x - 8, function()
    return ctx.perf and ctx.perf.text or v.versions
  end, soft, RIGHT)
end

return M
