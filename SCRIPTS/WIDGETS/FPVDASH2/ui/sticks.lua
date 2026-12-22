-- Both gimbals, following the radio's sticks, with values beside them.
-- When the quad has GPS: satellites at the left edge, position at the right.

local M = {}

local NAMES = { ail = "ROLL", ele = "PITCH", thr = "THR", rud = "YAW" }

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
  out[#out + 1] = { type = "circle", x = cx, y = cy, radius = dot, filled = true, color = c.ok,
    pos = function()
      return cx + math.floor(v.percent[ix] * travel / 100 + 0.5), cy - math.floor(v.percent[iy] * travel / 100 + 0.5)
    end }
end

function M.build(out, layout, ctx)
  local d, th, v = ctx.draw, ctx.theme, ctx.view
  local c, tiny, small = th.colors, th.fonts.tiny, th.fonts.small
  local r, pad = layout.sticks, layout.pad
  d.panel(out, th, r)

  local size = r.h - 8
  local block = tiny.h + small.h
  local gap = math.floor((r.h - 2 * block) / 3)
  local textW = d.textWidth(small, "-100%") + 2

  -- Mirrored around the middle: text, box, mode, box, text.
  local mid = r.x + math.floor(r.w / 2)
  local modeHalf = math.floor(d.textWidth(tiny, "MODE 4") / 2) + 2
  local offset = modeHalf + pad
  local boxX = { mid - offset - size, mid + offset }
  local textX = { boxX[1] - pad - textW, boxX[2] + size + pad }

  for side = 1, 2 do
    local ix, iy = side * 2 - 1, side * 2
    local align = side == 1 and RIGHT or LEFT
    gimbal(out, ctx, boxX[side], r.y + 4, size, ix, iy)
    d.metric(out, th, textX[side], r.y + gap, textW, NAMES[v.axis[ix]], function() return v.percentText[ix] end, nil, align)
    d.metric(out, th, textX[side], r.y + 2 * gap + block, textW, NAMES[v.axis[iy]], function() return v.percentText[iy] end, nil, align)
  end

  d.label(out, tiny, mid - modeHalf, r.y + math.floor((r.h - tiny.h) / 2), 2 * modeHalf, "MODE " .. v.stickMode, c.caption, CENTER)

  local row1, row2 = r.y + gap, r.y + 2 * gap + block
  local edge = r.x + r.w - pad
  local gpsX = textX[2] + textW + 4
  local gpsW = edge - gpsX
  local function gps(...)
    for _, label in ipairs({ ... }) do
      label.visible = function() return v.showGps end
    end
  end

  gps(d.metric(out, th, r.x + pad, row1, textX[1] - r.x - pad - 4, "SATS", function() return v.sats end,
    function() return v.satsLevel == "none" and c.text or c[v.satsLevel] end))
  if v.degrees then
    gps(d.metric(out, th, gpsX, row1, gpsW, function() return v.latName end, function() return v.latText end, nil, RIGHT))
    gps(d.metric(out, th, gpsX, row2, gpsW, function() return v.lonName end, function() return v.lonText end, nil, RIGHT))
  else
    local top = r.y + math.floor((r.h - tiny.h - 3 * small.h) / 2)
    gps(d.label(out, tiny, gpsX, top, gpsW, "MGRS", c.caption, RIGHT))
    for i = 1, 3 do
      gps(d.label(out, small, gpsX, top + tiny.h + (i - 1) * small.h, gpsW, function() return v.grid[i] end, c.text, RIGHT))
    end
  end
end

return M
