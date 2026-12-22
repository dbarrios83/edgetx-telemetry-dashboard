-- Both gimbals, following the radio's sticks, with values beside them.
-- When the quad has GPS: position at both edges, satellites in the middle.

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
  local c, tiny, small, normal = th.colors, th.fonts.tiny, th.fonts.small, th.fonts.normal
  local r, pad = layout.sticks, layout.pad
  d.panel(out, th, r)

  local size = r.h - 8
  local block = small.h + normal.h
  local gap = math.floor((r.h - 2 * block) / 3)
  local textW = d.textWidth(normal, "-100%") + 2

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

  d.label(out, tiny, mid - modeHalf, r.y + gap, 2 * modeHalf, "MODE " .. v.stickMode, c.caption, CENTER)

  local row1, row2 = r.y + gap, r.y + 2 * gap + block
  local edge = r.x + r.w - pad
  local gpsX = textX[2] + textW + 4
  local gpsW = edge - gpsX
  local function gps(...)
    for _, label in ipairs({ ... }) do
      label.visible = function() return v.showGps end
    end
  end

  gps(d.metric(out, th, mid - modeHalf, row2, 2 * modeHalf, "SATS", function() return v.sats end,
    function() return v.satsLevel == "none" and c.text or c[v.satsLevel] end, CENTER))

  -- A longitude has up to nine characters: one size smaller to fit.
  local function position(x, w, name, text, align)
    gps(d.label(out, small, x, row1, w, name, c.caption, align),
      d.label(out, small, x, row1 + small.h, w, text, c.text, align))
  end
  local leftX = r.x + pad
  local leftW = textX[1] - leftX - 4
  if v.degrees then
    position(leftX, leftW, function() return v.latName end, function() return v.latText end)
    position(gpsX, gpsW, function() return v.lonName end, function() return v.lonText end, RIGHT)
  else
    position(leftX, leftW, "MGRS", function() return v.grid[1] end)
    position(gpsX, gpsW, "GRID", function() return v.grid[2] end, RIGHT)
  end
end

return M
