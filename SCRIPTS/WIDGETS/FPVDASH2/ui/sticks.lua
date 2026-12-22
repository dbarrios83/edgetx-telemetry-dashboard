-- Both gimbals, following the radio's sticks, with values beside them.

local M = {}

local NAMES = { ail = "ROLL", ele = "PITCH", thr = "THROTTLE", rud = "YAW" }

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
  local textW = d.textWidth(tiny, "THROTTLE") + 6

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
end

return M
