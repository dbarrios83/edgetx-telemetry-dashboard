-- The two bottom strips: flight values, then timers and versions.

local M = {}

local function strip(out, ctx, r, pad, items)
  local d, th = ctx.draw, ctx.theme
  local c, tiny, small = th.colors, th.fonts.tiny, th.fonts.small
  d.panel(out, th, r)

  local total = 0
  for i = 1, #items do total = total + items[i].share end

  -- Caption above the value where there is room, else beside it.
  local stacked = r.h >= tiny.h + small.h
  local x, inner = r.x + pad, r.w - pad
  for i = 1, #items do
    local item = items[i]
    local w = math.floor(inner * item.share / total)
    if stacked then
      d.metric(out, th, x, r.y + math.floor((r.h - tiny.h - small.h) / 2), w - 4, item.name, item.text, item.color)
    else
      local name = item.short or item.name
      local nameW = d.textWidth(tiny, name) + 4
      local y = r.y + math.floor((r.h - small.h) / 2)
      d.label(out, tiny, x, y + small.h - tiny.h - 2, nameW, name, c.caption)
      d.label(out, small, x + nameW, y, w - nameW - 2, item.text, item.color or c.text)
    end
    x = x + w
  end
end

function M.build(out, layout, ctx)
  local v, c = ctx.view, ctx.theme.colors
  strip(out, ctx, layout.strip1, layout.pad, {
    { name = "CURRENT", share = 22, text = function() return v.current end },
    { name = "USED", share = 23, text = function() return v.used end },
    { name = "SATS", share = 13, text = function() return v.sats end,
      color = function() return v.satsLevel == "none" and c.text or c[v.satsLevel] end },
    { name = "MODE", share = 25, text = function() return v.mode end },
    { name = "SNR", share = 16, text = function() return v.snr end },
  })
  strip(out, ctx, layout.strip2, layout.pad, {
    { name = "TIMER 1", short = "T1", share = 18, text = function() return v.timers[1] end },
    { name = "TIMER 2", short = "T2", share = 18, text = function() return v.timers[2] end },
    { name = "TIMER 3", short = "T3", share = 18, text = function() return v.timers[3] end },
    { name = "ELRS", share = 20, text = function() return v.elrs end },
    { name = "EDGETX", share = 23, text = function() return v.edgetx end },
  })
end

return M
