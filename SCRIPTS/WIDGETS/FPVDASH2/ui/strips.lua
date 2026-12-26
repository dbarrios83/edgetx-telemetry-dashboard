-- The bottom row: flight mode, signal to noise and downlink quality on the
-- left, timers on the right. Every value gets the same width and is centred in it.

local M = {}

local function strip(out, ctx, r, items)
  local d, th = ctx.draw, ctx.theme
  d.panel(out, th, r)

  local y = r.y + math.floor((r.h - th.fonts.caption.h - th.fonts.value.h) / 2)
  for i = 1, #items do
    local x = r.x + math.floor((i - 1) * r.w / #items)
    local w = r.x + math.floor(i * r.w / #items) - x
    local text = items[i][2]
    local _, value = d.metric(out, th, x, y, w, items[i][1], text, nil, CENTER)
    -- A long flight mode name drops one size, to stay off the panel's
    -- edge, and is shortened if that isn't enough. Numbers never are.
    -- Measured only when the text changes.
    local shown, flag, short
    local function measure()
      local now = text()
      if now ~= shown then
        local font = d.textWidth(th.fonts.value, now) <= w - 10 and th.fonts.value or th.fonts.small
        shown, flag = now, font.flag
        short = items[i].isName and d.fitName(font, now, w - 6) or now
      end
    end
    value.font = function() measure() return flag end
    value.text = function() measure() return short end
  end
end

function M.build(out, layout, ctx)
  local v = ctx.view
  strip(out, ctx, layout.flight, {
    { "MODE", function() return v.mode end, isName = true },
    { "SNR", function() return v.snr end },
    { "DOWNLINK", function() return v.downlink end },
  })
  strip(out, ctx, layout.timers, {
    { "TIMER 1", function() return v.timers[1] end },
    { "TIMER 2", function() return v.timers[2] end },
    { "TIMER 3", function() return v.timers[3] end },
  })
end

return M
