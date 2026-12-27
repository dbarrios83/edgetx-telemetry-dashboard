-- ELRS link: big link quality, segmented bar, and three values below.

local M = {}

function M.build(out, layout, ctx)
  local d, th, v = ctx.draw, ctx.theme, ctx.view
  local c, caption, value = th.colors, th.fonts.caption, th.fonts.value
  local r, pad = layout.link, layout.pad
  local big = r.h >= 150 and th.fonts.huge or th.fonts.large
  d.panel(out, th, r)

  local x, w = r.x + pad, r.w - 2 * pad
  local top = r.y + math.floor(pad / 4) + 1
  local lqW = d.textWidth(big, "100%") + 6
  local captionY = top + big.h - caption.h - math.floor(big.h / 6)
  d.label(out, big, x, top, lqW, function() return v.lq end, c.text)
  d.label(out, caption, x + lqW + 4, captionY, w - lqW - 4, "LINK QUALITY", c.caption)

  local valuesY = r.y + r.h - math.floor(pad / 4) - caption.h - value.h
  local barY = top + big.h + 2
  local barH = valuesY - barY - math.floor(pad / 3) - 1
  local count = v.segmentCount
  local gap = math.max(3, math.floor(w / 100))
  local segW = math.floor((w - gap * (count - 1)) / count)
  -- The first and last segment touch the edges; rounding goes to the gaps.
  local step = (w - segW) / (count - 1)
  for i = 1, count do
    out[#out + 1] = { type = "rectangle", x = x + math.floor((i - 1) * step + 0.5), y = barY, w = segW, h = barH,
      rounded = 2, filled = true,
      color = function() return i <= v.segments and c[v.lqLevel] or c.track end }
  end

  -- Lined up with the bar: left edge, middle, right edge.
  local col = math.floor(w / 3)
  d.metric(out, th, x, valuesY, col, "RSSI", function() return v.rssi end)
  d.metric(out, th, x + math.floor((w - col) / 2), valuesY, col, "RATE", function() return v.rate end, nil, CENTER)
  d.metric(out, th, x + w - col, valuesY, col, "POWER", function() return v.power end, nil, RIGHT)
end

return M
