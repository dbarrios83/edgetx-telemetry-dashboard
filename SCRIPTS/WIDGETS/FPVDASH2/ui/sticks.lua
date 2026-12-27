-- Both gimbals, following the radio's sticks. When the quad has GPS:
-- satellites between them and the position at both sides.

local M = {}

local function gimbal(out, ctx, x, y, size, ix, iy)
  local c, v = ctx.theme.colors, ctx.view
  local half = math.floor(size / 2)
  local cx, cy = x + half, y + half
  local dot = math.max(4, math.floor(size / 13))
  local travel = half - dot - 3

  out[#out + 1] = { type = "rectangle", x = x, y = y, w = size, h = size, rounded = 5, filled = true, color = c.well }
  out[#out + 1] = { type = "rectangle", x = x, y = y, w = size, h = size, rounded = 5, thickness = 1, color = c.grid }
  out[#out + 1] = { type = "vline", x = cx, y = y + 4, w = 1, h = size - 8, color = c.grid, dashGap = 3, dashWidth = 3 }
  out[#out + 1] = { type = "hline", x = x + 4, y = cy, w = size - 8, h = 1, color = c.grid, dashGap = 3, dashWidth = 3 }
  local function dotAt(up)
    return cx - up + math.floor(v.percent[ix] * travel / 100 + 0.5), cy - up - math.floor(v.percent[iy] * travel / 100 + 0.5)
  end
  out[#out + 1] = { type = "circle", x = cx, y = cy, radius = dot, filled = true, color = c.accent or c.ok,
    pos = function() return dotAt(0) end }
  if c.shine then
    local up = math.floor(dot / 3 + 0.5)
    out[#out + 1] = { type = "circle", x = cx - up, y = cy - up, radius = up, filled = true, color = c.shine,
      pos = function() return dotAt(up) end }
  end
end

function M.build(out, layout, ctx)
  local d, th, v = ctx.draw, ctx.theme, ctx.view
  local c, caption, value = th.colors, th.fonts.caption, th.fonts.value
  local r, pad = layout.sticks, layout.pad
  d.panel(out, th, r)

  local size = math.min(r.h - 8, math.floor(r.w * 0.17))
  size = size - size % 2 -- even, so the middle is a whole pixel
  local rowY = r.y + math.floor((r.h - caption.h - value.h) / 2)

  -- Mirrored around the middle: position, box, satellites, box, position.
  local mid = r.x + math.floor(r.w / 2)
  local half = math.floor(d.textWidth(caption, "SATS") / 2) + 2
  local offset = half + pad
  local boxX = { mid - offset - size, mid + offset }
  for side = 1, 2 do
    gimbal(out, ctx, boxX[side], r.y + math.floor((r.h - size) / 2), size, side * 2 - 1, side * 2)
  end

  local function gps(...)
    for _, label in ipairs({ ... }) do
      label.visible = function() return v.showGps end
    end
  end
  gps(d.metric(out, th, mid - half, rowY, 2 * half, "SATS", function() return v.sats end,
    function() return v.satsLevel == "none" and c.text or c[v.satsLevel] end, CENTER))

  local sideW = boxX[1] - r.x - 4
  local leftX, rightX = r.x + 2, boxX[2] + size + 2
  if v.degrees then
    gps(d.metric(out, th, leftX, rowY, sideW, function() return v.latName end, function() return v.latText end, nil, CENTER))
    gps(d.metric(out, th, rightX, rowY, sideW, function() return v.lonName end, function() return v.lonText end, nil, CENTER))
  else
    gps(d.metric(out, th, leftX, rowY, sideW, "MGRS", function() return v.grid[1] end, nil, CENTER))
    gps(d.metric(out, th, rightX, rowY, sideW, "GRID", function() return v.grid[2] end, nil, CENTER))
  end
end

return M
