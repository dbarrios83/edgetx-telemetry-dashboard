-- Model name, link status, clock and radio battery.

local M = {}

function M.build(out, layout, ctx)
  local d, th, v = ctx.draw, ctx.theme, ctx.view
  local c, bold, value, tiny = th.colors, th.fonts.bold, th.fonts.value, th.fonts.tiny
  local r, pad = layout.header, layout.pad
  local ink, soft = c.ink or c.text, c.ink or c.caption
  if c.gold then d.goldBar(out, r.w, r.h) end

  local left = layout.logoW + pad
  local right = r.w - pad
  local top = math.floor((r.h - bold.h - value.h) / 2)
  local row2 = top + bold.h

  -- Room for the widest date, since the screen isn't rebuilt at midnight.
  local clockW = 0
  for month = 1, 12 do
    clockW = math.max(clockW, d.textWidth(value, ctx.clock(30, month, 0, 0)) + 4)
  end
  local clockY = top + math.floor((bold.h - value.h) / 2)
  d.label(out, value, right - clockW, clockY, clockW, function() return v.clock end, ink, RIGHT)

  local nameW = right - clockW - pad - left
  local shown, short
  d.label(out, bold, left, top, nameW, function()
    if v.model ~= shown then
      shown, short = v.model, d.fitName(bold, v.model, nameW)
    end
    return short
  end, ink)

  -- Radio battery: volts at the edge, drawn battery to its left.
  local voltsW = d.textWidth(value, "88.8V")
  local iconH = math.floor(value.h * 0.6)
  local iconW = iconH * 2
  local iconX = right - voltsW - 8 - iconW
  local iconY = row2 + math.floor((value.h - iconH) / 2)
  local levelColor = function() return c[v.radioLevel] end
  d.label(out, value, right - voltsW, row2, voltsW, function() return v.radioV end, ink, RIGHT)
  -- Level colours need a dark ground to stand out on gold.
  if c.gold then
    out[#out + 1] = { type = "rectangle", x = iconX, y = iconY, w = iconW, h = iconH, filled = true, color = c.ink }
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
    local tagW = d.textWidth(value, tag) + 10
    out[#out + 1] = { type = "rectangle", x = left, y = row2 + 1, w = tagW, h = value.h - 1, rounded = 3, filled = true, color = c.warn }
    d.label(out, value, left + 5, row2, tagW - 5, tag, c.panel)
    dotX = left + tagW + 8
  end

  local dotR = math.floor(value.h / 4)
  dotX = dotX + dotR
  local statusX = dotX + dotR + 5
  local statusW = d.textWidth(value, "NO TELEMETRY") + 4
  if c.gold then
    out[#out + 1] = { type = "circle", x = dotX, y = row2 + math.floor(value.h / 2), radius = dotR + 2, filled = true, color = c.ink }
  end
  out[#out + 1] = { type = "circle", x = dotX, y = row2 + math.floor(value.h / 2), radius = dotR, filled = true,
    color = function() return c[v.statusLevel] end }
  d.label(out, value, statusX, row2, statusW, function() return v.status end, ink)

  -- Versions, or the speed figures while showPerf is on.
  local x = statusX + statusW
  d.label(out, tiny, x, row2 + math.floor((value.h - tiny.h) / 2) + 1, iconX - x - 8, function()
    return ctx.perf and ctx.perf.text or v.versions
  end, soft, RIGHT)
end

return M
