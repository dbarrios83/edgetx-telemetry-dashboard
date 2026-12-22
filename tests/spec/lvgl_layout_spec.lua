-- FPVDASH2 demo: nothing is cut off, overlaps or leaves the screen.
return function(t, _, paths)
  local ui = dofile(paths.TESTS_DIR .. "lvgl_mock.lua")
  local SCREENS = { { w = 480, h = 272 }, { w = 480, h = 320 }, { w = 800, h = 480 } }
  local STATES = { "normal", "warning", "no telemetry", "long names", "no gps" }

  local function eachScreen(fn)
    for _, s in ipairs(SCREENS) do
      for state, name in ipairs(STATES) do
        for gpsFormat, format in ipairs({ "degrees", "military" }) do
          for textSize, size in ipairs({ "large", "medium", "small" }) do
            t.it(s.w .. "x" .. s.h .. " " .. name .. ", " .. format .. ", " .. size .. " text", function()
              ui.run(paths, { w = s.w, h = s.h, state = state, gpsFormat = gpsFormat, textSize = textSize }, function(app) fn(s, app) end)
            end)
          end
        end
      end
    end
  end

  t.describe("FPVDASH2 every text fits its space", function()
    eachScreen(function()
      for _, l in ipairs(ui.labels()) do
        t.assertTrue(l.w <= l.room, "'" .. l.text .. "' needs " .. l.w .. " px, has " .. l.room)
      end
    end)
  end)

  t.describe("FPVDASH2 texts don't overlap", function()
    eachScreen(function()
      local labels = ui.labels()
      for i = 1, #labels do
        for j = i + 1, #labels do
          local a, b = labels[i], labels[j]
          -- 2 px: line heights include blank space under the letters.
          local apart = a.x + a.w <= b.x or b.x + b.w <= a.x or a.y + a.h - 2 <= b.y or b.y + b.h - 2 <= a.y
          t.assertTrue(apart, "'" .. a.text .. "' overlaps '" .. b.text .. "'")
        end
      end
    end)
  end)

  t.describe("FPVDASH2 everything is on screen, in whole pixels", function()
    eachScreen(function(s)
      for _, o in ipairs(ui.objects) do
        local x, y, w, h = o.x, o.y, o.w, o.h
        if o.radius then
          x, y, w, h = x - o.radius, y - o.radius, 2 * o.radius, 2 * o.radius
        end
        for _, n in ipairs({ x, y, w, h }) do
          t.assertEqual(math.floor(n), n, o.type .. " has a fractional position or size")
        end
        t.assertTrue(x >= 0 and y >= 0 and w > 0 and h > 0 and x + w <= s.w and y + h <= s.h,
          o.type .. " leaves the screen: " .. x .. "," .. y .. " " .. w .. "x" .. h)
      end
    end)
  end)

  t.describe("FPVDASH2 panels", function()
    for _, s in ipairs(SCREENS) do
      t.it(s.w .. "x" .. s.h .. " battery and link are the same width", function()
        ui.run(paths, s, function(app)
          t.assertEqual(app.instance.layout.battery.w, app.instance.layout.link.w)
        end)
      end)

      t.it(s.w .. "x" .. s.h .. " bottom values are centred in equal spaces", function()
        for state = 1, #STATES do
          ui.run(paths, { w = s.w, h = s.h, state = state }, function(app)
            for name, count in pairs({ strip1 = 4, strip2 = 3 }) do
              local r = app.instance.layout[name]
              local cellW = r.w / count
              for cell = 0, count - 1 do
                local first, last, found = s.w, 0, 0
                for _, l in ipairs(ui.labels()) do
                  if l.y >= r.y and l.y < r.y + r.h and math.floor((l.x + l.w / 2 - r.x) / cellW) == cell then
                    first, last, found = math.min(first, l.x), math.max(last, l.x + l.w), found + 1
                  end
                end
                t.assertEqual(found, 2)
                t.assertNear((first + last) / 2, r.x + (cell + 0.5) * cellW, 3, name .. " value " .. cell + 1)
              end
            end
          end)
        end
      end)
    end

    for _, s in ipairs(SCREENS) do
      t.it(s.w .. "x" .. s.h .. " panels follow each other without overlap", function()
        ui.run(paths, s, function(app)
          local l = app.instance.layout
          t.assertEqual(l.battery.y, l.link.y)
          t.assertTrue(l.battery.x + l.battery.w < l.link.x)
          local order = { l.header, l.battery, l.sticks, l.strip1, l.strip2 }
          for i = 2, #order do
            t.assertTrue(order[i - 1].y + order[i - 1].h < order[i].y, "panel " .. i .. " touches the one above")
          end
        end)
      end)
    end

    t.it("asks for App Mode instead of squeezing into a smaller zone", function()
      ui.run(paths, { w = 230, h = 130 }, function()
        local labels = ui.labels()
        t.assertEqual(#labels, 1)
        t.assertTrue(labels[1].text:find("App Mode", 1, true) ~= nil)
      end)
    end)
  end)
end
