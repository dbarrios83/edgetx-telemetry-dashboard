-- Ring filled by volts per cell, with pack volts and cell count beside it.

local M = {}

function M.build(out, layout, ctx)
  local d, th, v = ctx.draw, ctx.theme, ctx.view
  local c, large, small, tiny = th.colors, th.fonts.large, th.fonts.small, th.fonts.tiny
  local r, pad = layout.battery, layout.pad
  d.panel(out, th, r)

  local radius = math.floor((r.h - 12) / 2)
  local thickness = math.max(6, math.floor(radius / 6))
  local cx = r.x + pad + radius
  local cy = r.y + math.floor(r.h / 2)

  -- Angles start at 3 o'clock, so 270 is the top. A start equal to the
  -- end would be ambiguous: stop at 359, and hide the arc when empty.
  local function sweep() return math.floor(359 * v.cellFill) end
  out[#out + 1] = { type = "arc", x = cx, y = cy, radius = radius, thickness = thickness, rounded = true,
    bgStartAngle = 0, bgEndAngle = 360, bgColor = c.track, bgOpacity = 255,
    startAngle = 270,
    endAngle = function() return (270 + sweep()) % 360 end,
    color = function() return c[v.cellLevel] end,
    opacity = function() return sweep() > 0 and 255 or 0 end }

  local textY = cy - math.floor((large.h + tiny.h) / 2)
  local inner = 2 * (radius - thickness)
  d.label(out, large, cx - radius + thickness, textY, inner, function() return v.cellV end, c.text, CENTER)
  d.label(out, tiny, cx - radius + thickness, textY + large.h - 2, inner, "V / CELL", c.caption, CENTER)

  local x = cx + radius + pad
  local w = r.x + r.w - 4 - x
  local block = tiny.h + small.h
  local gap = math.floor((r.h - tiny.h - 2 * block) / 4)
  d.label(out, tiny, x, r.y + gap, w, "BATTERY", c.caption)
  d.metric(out, th, x, r.y + 2 * gap + tiny.h, w, "PACK", function() return v.packV end)
  d.metric(out, th, x, r.y + 3 * gap + tiny.h + block, w, "CELLS", function() return v.cells end)
end

return M
