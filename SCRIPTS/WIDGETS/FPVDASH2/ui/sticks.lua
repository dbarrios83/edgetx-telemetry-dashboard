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
  local halfW = math.floor(r.w / 2)
  local block = tiny.h + small.h
  local gap = math.floor((r.h - 2 * block) / 3)
  out[#out + 1] = { type = "vline", x = r.x + halfW, y = r.y + 8, w = 1, h = r.h - 16, color = c.border }

  for side = 0, 1 do
    local ix, iy = side * 2 + 1, side * 2 + 2
    local x = r.x + side * halfW + pad
    gimbal(out, ctx, x, r.y + 4, size, ix, iy)
    local tx = x + size + pad
    local tw = d.textWidth(tiny, "THROTTLE") + 6
    d.metric(out, th, tx, r.y + gap, tw, NAMES[v.axis[ix]], function() return v.percentText[ix] end)
    d.metric(out, th, tx, r.y + 2 * gap + block, tw, NAMES[v.axis[iy]], function() return v.percentText[iy] end)
  end

  local modeW = d.textWidth(tiny, "MODE 4") + 4
  d.label(out, tiny, r.x + r.w - pad - modeW, r.y + gap, modeW, "MODE " .. v.stickMode, c.caption, RIGHT)
end

return M
