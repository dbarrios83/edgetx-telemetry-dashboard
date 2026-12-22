-- The two bottom strips: mode, signal to noise and versions, then timers.
-- Every value gets the same width and is centred in it.

local M = {}

local function strip(out, ctx, r, items)
  local d, th = ctx.draw, ctx.theme
  local c, tiny, small = th.colors, th.fonts.tiny, th.fonts.small
  d.panel(out, th, r)

  -- Caption above the value where there is room, else beside it.
  local stacked = r.h >= tiny.h + small.h
  for i = 1, #items do
    local item = items[i]
    local x = r.x + math.floor((i - 1) * r.w / #items)
    local w = r.x + math.floor(i * r.w / #items) - x
    if stacked then
      d.metric(out, th, x, r.y + math.floor((r.h - tiny.h - small.h) / 2), w, item.name, item.text, nil, CENTER)
    else
      -- Caption and value are centred together, so they move when the
      -- value gets longer or shorter. Measured only when it changes.
      local nameW = d.textWidth(tiny, item.name) + 4
      local y = r.y + math.floor((r.h - small.h) / 2)
      local shown, left
      local function start()
        local text = item.text()
        if text ~= shown then
          shown = text
          left = x + math.max(2, math.floor((w - nameW - d.textWidth(small, text)) / 2))
        end
        return left
      end
      local nameY = y + small.h - tiny.h - 2
      d.label(out, tiny, x, nameY, nameW, item.name, c.caption).pos = function() return start(), nameY end
      d.label(out, small, x + nameW, y, w - nameW - 2, item.text, c.text).pos = function() return start() + nameW, y end
    end
  end
end

function M.build(out, layout, ctx)
  local v = ctx.view
  strip(out, ctx, layout.strip1, {
    { name = "MODE", text = function() return v.mode end },
    { name = "SNR", text = function() return v.snr end },
    { name = "ELRS", text = function() return v.elrs end },
    { name = "EDGETX", text = function() return v.edgetx end },
  })
  strip(out, ctx, layout.strip2, {
    { name = "TIMER 1", text = function() return v.timers[1] end },
    { name = "TIMER 2", text = function() return v.timers[2] end },
    { name = "TIMER 3", text = function() return v.timers[3] end },
  })
end

return M
