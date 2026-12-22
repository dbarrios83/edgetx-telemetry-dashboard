-- The bottom strip: flight mode, signal to noise and the three timers.
-- Every value gets the same width and is centred in it.

local M = {}

function M.build(out, layout, ctx)
  local d, th, v = ctx.draw, ctx.theme, ctx.view
  local r = layout.strip
  local items = {
    { "MODE", function() return v.mode end },
    { "SNR", function() return v.snr end },
    { "TIMER 1", function() return v.timers[1] end },
    { "TIMER 2", function() return v.timers[2] end },
    { "TIMER 3", function() return v.timers[3] end },
  }
  d.panel(out, th, r)

  local y = r.y + math.floor((r.h - th.fonts.small.h - th.fonts.normal.h) / 2)
  for i = 1, #items do
    local x = r.x + math.floor((i - 1) * r.w / #items)
    local w = r.x + math.floor(i * r.w / #items) - x
    d.metric(out, th, x, y, w, items[i][1], items[i][2], nil, CENTER)
  end
end

return M
