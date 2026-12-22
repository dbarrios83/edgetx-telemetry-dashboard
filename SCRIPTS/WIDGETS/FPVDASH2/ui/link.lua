-- ELRS link: big link quality, segmented bar, and three values below.

local M = {}

function M.build(out, layout, ctx)
  local d, th, v = ctx.draw, ctx.theme, ctx.view
  local c, small, normal = th.colors, th.fonts.small, th.fonts.normal
  local r, pad = layout.link, layout.pad
  local big = r.h >= 150 and th.fonts.huge or th.fonts.large
  d.panel(out, th, r)

  local x, w = r.x + pad, r.w - 2 * pad
  local top = r.y + math.floor(pad / 4) + 1
  local lqW = d.textWidth(big, "100%") + 6
  local captionY = top + big.h - small.h - math.floor(big.h / 6)
  d.label(out, big, x, top, lqW, function() return v.lq end, c.text)
  d.label(out, small, x + lqW + 4, captionY, w - lqW - 4, "LINK QUALITY", c.caption)
  d.label(out, small, x + math.floor(w / 2), top + 2, w - math.floor(w / 2), "ELRS", c.caption, RIGHT)

  local valuesY = r.y + r.h - math.floor(pad / 4) - small.h - normal.h
  local barY = top + big.h + 2
  local barH = valuesY - barY - math.floor(pad / 3) - 1
  local count = v.segmentCount
  local gap = math.max(3, math.floor(w / 100))
  local segW = math.floor((w - gap * (count - 1)) / count)
  for i = 1, count do
    out[#out + 1] = { type = "rectangle", x = x + (i - 1) * (segW + gap), y = barY, w = segW, h = barH,
      rounded = 2, filled = true,
      color = function() return i <= v.segments and c[v.lqLevel] or c.track end }
  end

  local col = math.floor(w / 3)
  d.metric(out, th, x, valuesY, col - 4, "RSSI", function() return v.rssi end)
  d.metric(out, th, x + col, valuesY, col - 4, "RATE", function() return v.rate end)
  d.metric(out, th, x + 2 * col, valuesY, col - 4, "POWER", function() return v.power end)
end

return M
