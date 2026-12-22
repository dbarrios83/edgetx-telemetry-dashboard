-- The two bottom strips: mode, signal to noise and versions, then timers.
-- Every value gets the same width and is centred in it.

local M = {}

local function strip(out, ctx, r, items)
  local d, th = ctx.draw, ctx.theme
  local c, small, normal = th.colors, th.fonts.small, th.fonts.normal
  d.panel(out, th, r)

  -- Caption above the value where there is room, else beside it.
  local stacked = r.h >= small.h + normal.h
  for i = 1, #items do
    local item = items[i]
    local x = r.x + math.floor((i - 1) * r.w / #items)
    local w = r.x + math.floor(i * r.w / #items) - x
    if stacked then
      d.metric(out, th, x, r.y + math.floor((r.h - small.h - normal.h) / 2), w, item.name, item.text, nil, CENTER)
    else
      -- Caption and value are centred together, so they move when the
      -- value gets longer or shorter. Measured only when it changes. A
      -- very long value (a flight mode name) drops one size to fit.
      local nameW = d.textWidth(small, item.name) + 4
      local shown, left, font
      local function measure()
        local text = item.text()
        if text ~= shown then
          shown, font = text, normal
          local textW = d.textWidth(normal, text)
          if nameW + textW > w - 6 then
            font, textW = small, d.textWidth(small, text)
          end
          left = x + math.max(2, math.floor((w - nameW - textW) / 2))
        end
      end
      local nameY = r.y + math.floor((r.h - small.h) / 2)
      d.label(out, small, x, nameY, nameW, item.name, c.caption).pos = function()
        measure()
        return left, nameY
      end
      local value = d.label(out, normal, x + nameW, r.y, w - nameW - 2, item.text, c.text)
      value.pos = function()
        measure()
        return left + nameW, r.y + math.floor((r.h - font.h) / 2)
      end
      value.font = function()
        measure()
        return font.flag
      end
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
