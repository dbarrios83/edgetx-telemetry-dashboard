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
        -- The large font is empty in its top pixels, so the model name may start there.
        local top = o.type == "label" and h == ui.fonts[4].h and -3 or 0
        t.assertTrue(x >= 0 and y >= top and w > 0 and h > 0 and x + w <= s.w and y + h <= s.h,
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

      t.it(s.w .. "x" .. s.h .. " battery values keep the same margin on both sides", function()
        for state = 1, #STATES do
          ui.run(paths, { w = s.w, h = s.h, state = state }, function(app)
            local r, pad = app.instance.layout.battery, app.instance.layout.pad
            local ring, at = ui.find("arc")[1], {}
            for _, l in ipairs(ui.labels()) do at[l.text] = l end
            for _, name in ipairs({ "PACK", "CELLS" }) do
              t.assertEqual(at[name].x, ring.x + ring.radius + pad)
            end
            for _, name in ipairs({ "CURRENT", "USED" }) do
              t.assertEqual(at[name].x + at[name].w, r.x + r.w - pad)
            end
          end)
        end
      end)

      t.it(s.w .. "x" .. s.h .. " link bar and its values fill the panel evenly", function()
        for state = 1, #STATES do
          ui.run(paths, { w = s.w, h = s.h, state = state }, function(app)
            local r, pad = app.instance.layout.link, app.instance.layout.pad
            local left, right = r.x + pad, r.x + r.w - pad
            local first, last = s.w, 0
            for _, o in ipairs(ui.find("rectangle")) do
              if type(o.color) == "function" and not o.size and o.y > r.y then
                first, last = math.min(first, o.x), math.max(last, o.x + o.w)
              end
            end
            t.assertEqual(first, left)
            t.assertEqual(last, right)

            local values = {}
            for _, l in ipairs(ui.labels()) do
              if l.text == "RSSI" or l.text == "RATE" or l.text == "POWER" then values[l.text] = l end
            end
            t.assertEqual(values.RSSI.x, left)
            t.assertNear(values.RATE.x + values.RATE.w / 2, (left + right) / 2, 1)
            t.assertEqual(values.POWER.x + values.POWER.w, right)
          end)
        end
      end)

      t.it(s.w .. "x" .. s.h .. " bottom values are centred in equal spaces", function()
        for state = 1, #STATES do
          ui.run(paths, { w = s.w, h = s.h, state = state }, function(app)
            for name, count in pairs({ flight = 3, timers = 3 }) do
              local r = app.instance.layout[name]
              local cellW = r.w / count
              for cell = 0, count - 1 do
                local first, last, found = s.w, 0, 0
                for _, l in ipairs(ui.labels()) do
                  if l.x >= r.x and l.y >= r.y and l.y < r.y + r.h and math.floor((l.x + l.w / 2 - r.x) / cellW) == cell then
                    first, last, found = math.min(first, l.x), math.max(last, l.x + l.w), found + 1
                  end
                end
                t.assertEqual(found, 2)
                t.assertTrue(first >= r.x + 4 and last <= r.x + r.w - 4, name .. " value " .. cell + 1 .. " touches the edge")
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
          for _, key in ipairs({ "x", "w" }) do
            t.assertEqual(l.flight[key], l.battery[key])
            t.assertEqual(l.timers[key], l.link[key])
          end
          t.assertTrue(l.flight.y + l.flight.h < s.h)
          local order = { l.header, l.battery, l.sticks, l.flight }
          for i = 2, #order do
            t.assertTrue(order[i - 1].y + order[i - 1].h < order[i].y, "panel " .. i .. " touches the one above")
          end
        end)
      end)
    end

    t.it("gold header is as high as the EdgeTX logo, without gaps", function()
      for _, s in ipairs({ { 480, 272, 45 }, { 480, 320, 45 }, { 800, 480, 62 } }) do
        ui.run(paths, { w = s[1], h = s[2], colors = 3 }, function()
          local y = 0
          for i = 2, #ui.objects do
            local o = ui.objects[i]
            if o.x ~= 0 or o.w ~= s[1] then break end
            t.assertEqual(o.y, y)
            y = y + o.h
          end
          t.assertEqual(y, s[3])
        end)
      end
    end)

    t.it("model name is larger than the status, and a long one gets a smaller font", function()
      ui.run(paths, { w = 480, h = 320 }, function(app)
        local function named(text)
          for _, l in ipairs(ui.labels()) do
            if l.text:find(text, 1, true) == 1 then return l end
          end
        end
        t.assertTrue(named("Demo Quad").h > named("CONNECTED").h)
        local large = named("Demo Quad").h
        app.options.demoState = 5
        app.widget.update(app.instance, app.options)
        t.assertTrue(named("Long Range").h < large)
      end)
    end)

    t.it("asks for App Mode instead of squeezing into a smaller zone", function()
      ui.run(paths, { w = 230, h = 130, colors = 4 }, function(app)
        local labels = ui.labels()
        t.assertEqual(#labels, 1)
        t.assertTrue(labels[1].text:find("App Mode", 1, true) ~= nil)
        t.assertEqual(ui.objects[1].color, app.instance.theme.colors.panel) -- text is made for panels
      end)
    end)
  end)
end
