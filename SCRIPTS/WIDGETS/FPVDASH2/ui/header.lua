-- Model name, DEMO tag, link status, clock and radio battery.

local M = {}

function M.build(out, layout, ctx)
  local d, th, v = ctx.draw, ctx.theme, ctx.view
  local c, bold, value, tiny = th.colors, th.fonts.bold, th.fonts.value, th.fonts.tiny
  local r, pad = layout.header, layout.pad

  local left = layout.logoW + pad
  local right = r.w - pad
  local top = math.floor((r.h - bold.h - value.h) / 2)
  local row2 = top + bold.h

  local clockW = d.textWidth(value, v.clock) + 4
  local clockY = top + math.floor((bold.h - value.h) / 2)
  d.label(out, value, right - clockW, clockY, clockW, function() return v.clock end, c.text, RIGHT)

  local nameW = right - clockW - pad - left
  d.label(out, bold, left, top, nameW, d.fitName(bold, v.model, nameW), c.text)

  -- Radio battery: volts at the edge, drawn battery to its left.
  local voltsW = d.textWidth(value, "88.8V")
  local iconH = math.floor(value.h * 0.6)
  local iconW = iconH * 2
  local iconX = right - voltsW - 8 - iconW
  local iconY = row2 + math.floor((value.h - iconH) / 2)
  local levelColor = function() return c[v.radioLevel] end
  d.label(out, value, right - voltsW, row2, voltsW, function() return v.radioV end, c.text, RIGHT)
  out[#out + 1] = { type = "rectangle", x = iconX, y = iconY, w = iconW, h = iconH, thickness = 1, color = c.caption }
  out[#out + 1] = { type = "rectangle", x = iconX + iconW, y = iconY + math.floor(iconH / 4), w = 2,
    h = iconH - 2 * math.floor(iconH / 4), filled = true, color = c.caption }
  out[#out + 1] = { type = "rectangle", x = iconX + 2, y = iconY + 2, w = iconW - 4, h = iconH - 4, filled = true,
    color = levelColor,
    size = function() return math.max(1, math.floor((iconW - 4) * v.radioFill)), iconH - 4 end }

  -- Always on, so nobody takes these values for real ones.
  local tag = "DEMO"
  local tagW = d.textWidth(value, tag) + 10
  out[#out + 1] = { type = "rectangle", x = left, y = row2 + 1, w = tagW, h = value.h - 1, rounded = 3, filled = true, color = c.warn }
  d.label(out, value, left + 5, row2, tagW - 5, tag, c.panel)

  local dotR = math.floor(value.h / 4)
  local dotX = left + tagW + 8 + dotR
  local statusX = dotX + dotR + 5
  local statusW = d.textWidth(value, "NO TELEMETRY") + 4
  out[#out + 1] = { type = "circle", x = dotX, y = row2 + math.floor(value.h / 2), radius = dotR, filled = true,
    color = function() return c[v.statusLevel] end }
  d.label(out, value, statusX, row2, statusW, function() return v.status end, c.text)

  -- Versions, or the speed figures while showPerf is on.
  local x = statusX + statusW
  d.label(out, tiny, x, row2 + math.floor((value.h - tiny.h) / 2) + 1, iconX - x - 8, function()
    return ctx.perf and ctx.perf.text or v.versions
  end, c.caption, RIGHT)
end

return M
