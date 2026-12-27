-- FPVDASH2 demo: what the screen says in each state.
return function(t, _, paths)
  local ui = dofile(paths.TESTS_DIR .. "lvgl_mock.lua")
  local COLORS

  local function contrast(a, b)
    local function light(rgb)
      local sum = 0
      for i, share in ipairs({ 0.2126, 0.7152, 0.0722 }) do
        local c = math.floor(rgb / 256 ^ (3 - i)) % 256 / 255
        sum = sum + share * (c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4)
      end
      return sum
    end
    local x, y = light(a), light(b)
    return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05)
  end

  local function run(o, fn)
    o.w, o.h = o.w or 480, o.h or 320
    ui.run(paths, o, function(app)
      COLORS = app.instance.theme.colors
      fn(app)
    end)
  end

  local function shows(text)
    for _, l in ipairs(ui.labels()) do
      if l.text == text then return l end
    end
  end

  local function litSegments()
    local lit, color = 0, nil
    for _, o in ipairs(ui.find("rectangle")) do
      if type(o.color) == "function" and not o.size and o.color() ~= COLORS.track then
        lit, color = lit + 1, o.color()
      end
    end
    return lit, color
  end

  -- view.lua on its own, for exact limits.
  local function view(data, mode)
    local module = dofile(paths.ROOT_DIR .. "SCRIPTS/WIDGETS/FPVDASH2/view.lua")
    local v = module.create()
    data.timers = data.timers or {}
    module.update(v, data, { ail = 0, ele = 0, thr = 0, rud = 0 }, mode or 2)
    return v
  end

  t.describe("FPVDASH2 states", function()
    t.it("says DEMO in every state, on every screen", function()
      for _, s in ipairs({ { 480, 272 }, { 480, 320 }, { 800, 480 } }) do
        for state = 1, 5 do
          run({ w = s[1], h = s[2], state = state }, function() t.assertNotNil(shows("DEMO")) end)
        end
      end
    end)

    t.it("shows every flight value of today's widget", function()
      run({ state = 1 }, function()
        for _, text in ipairs({ "Demo Quad", "7.9V", "22 Dec  14:05", "CONNECTED", "3.85", "15.4V", "4S", "98%",
          "-72dBm", "250Hz", "100mW", "12.3A", "640mAh", "12", "ACRO", "+8dB", "100%", "02:31", "01:02", "00:00",
          "ELRS 3.5.3   EDGETX 2.12.2" }) do
          t.assertNotNil(shows(text), "missing: " .. text)
        end
      end)
    end)

    t.it("never says armed or disarmed", function()
      for state = 1, 5 do
        run({ state = state }, function()
          for _, l in ipairs(ui.labels()) do t.assertNil(l.text:upper():find("ARMED", 1, true)) end
        end)
      end
    end)

    t.it("without telemetry, telemetry panels show no number, no ring and no bar", function()
      run({ state = 3 }, function(app)
        t.assertNotNil(shows("NO TELEMETRY"))
        t.assertNotNil(shows("ELRS 3.5.3   EDGETX 2.12.2"))
        local l = app.instance.layout
        for _, r in ipairs({ l.battery, l.link, l.flight }) do
          for _, label in ipairs(ui.labels()) do
            if label.x >= r.x and label.x < r.x + r.w and label.y >= r.y and label.y < r.y + r.h then
              t.assertTrue(not label.text:find("%d"), "shows '" .. label.text .. "'")
            end
          end
        end
        t.assertEqual(litSegments(), 0)
        t.assertEqual(ui.value(ui.find("arc")[1].opacity), 0)
      end)
    end)

    for scheme, name in ipairs({ "light", "dark blue", "black and gold", "white and gold" }) do
      t.it("warning state uses amber and red, " .. name, function()
        run({ state = 2, colors = scheme }, function()
          local lit, color = litSegments()
          t.assertEqual(lit, 5)
          t.assertEqual(color, COLORS.bad)
          t.assertEqual(ui.value(ui.find("arc")[1].color), COLORS.warn)
          t.assertEqual(shows("6").color, COLORS.warn)
        end)
      end)

      t.it("text stands out from its panel, " .. name, function()
        run({ colors = scheme }, function()
          for _, key in ipairs({ "text", "caption", "ok", "warn", "bad" }) do
            t.assertTrue(contrast(COLORS[key], COLORS.panel) >= 4.5, key .. " is too faint")
          end
          if not COLORS.gold then
            t.assertTrue(contrast(COLORS.text, COLORS.canvas) >= 4.5, "header text is too faint")
          else
            local theme = dofile(paths.ROOT_DIR .. "SCRIPTS/WIDGETS/FPVDASH2/theme.lua")
            for part = 0, 100 do
              t.assertTrue(contrast(COLORS.ink, theme.goldAt(part / 100)) >= 4.5, "text on gold is too faint")
            end
          end
          t.assertTrue(contrast(shows("DEMO").color, COLORS.warn) >= 4.5, "DEMO tag is too faint")
        end)
      end)
    end

    t.it("colours change with the setting; black and gold as the default, without one, or with an unknown one", function()
      run({}, function(app)
        t.assertEqual(app.widget.options[1][1], "colors")
        t.assertEqual(app.widget.options[1][3], 3)
        t.assertEqual(COLORS.panel, 0x292829)
        for scheme, panel in ipairs({ 0xFFFFFF, 0x101C29, 0x292829, 0xFFFFFF, 0x292829 }) do
          app.options.colors = scheme
          app.widget.update(app.instance, app.options)
          t.assertEqual(app.instance.theme.colors.panel, panel)
        end
      end)
    end)

    t.it("text size changes with the setting; medium without one", function()
      run({}, function(app)
        local fonts = app.instance.theme.fonts
        t.assertEqual(fonts.caption, fonts.tiny)
        t.assertEqual(fonts.value, fonts.normal)
        for size, names in ipairs({ { "small", "normal" }, { "tiny", "normal" }, { "tiny", "small" } }) do
          app.options.textSize = size
          app.widget.update(app.instance, app.options)
          fonts = app.instance.theme.fonts
          t.assertEqual(fonts.caption, fonts[names[1]])
          t.assertEqual(fonts.value, fonts[names[2]])
        end
      end)
    end)

    t.it("shortens a long model name with dots", function()
      run({ state = 4 }, function()
        local found
        for _, l in ipairs(ui.labels()) do found = found or l.text:match("^Long Range.*%.%.%.$") end
        t.assertNotNil(found)
      end)
    end)

    t.it("timer 1 runs", function()
      run({ state = 1 }, function(app)
        ui.time = 500
        app.widget.refresh(app.instance)
        t.assertNotNil(shows("02:36"))
      end)
    end)
  end)

  t.describe("FPVDASH2 limits match today's widget", function()
    t.it("battery per cell", function()
      for _, c in ipairs({ { 4.2, "ok" }, { 3.71, "ok" }, { 3.7, "warn" }, { 3.51, "warn" }, { 3.5, "bad" }, { 0, "bad" } }) do
        t.assertEqual(view({ connected = true, cellV = c[1] }).cellLevel, c[2], c[1] .. " V")
      end
    end)
    t.it("link quality", function()
      for _, c in ipairs({ { 80, "ok" }, { 79, "warn" }, { 60, "warn" }, { 59, "bad" }, { 0, "bad" } }) do
        t.assertEqual(view({ connected = true, lq = c[1] }).lqLevel, c[2], c[1] .. " %")
      end
    end)
    t.it("satellites", function()
      for _, c in ipairs({ { 8, "ok" }, { 7, "warn" }, { 5, "warn" }, { 4, "bad" } }) do
        t.assertEqual(view({ connected = true, gps = true, sats = c[1] }).satsLevel, c[2], c[1] .. " satellites")
      end
    end)
    t.it("a real zero is shown, a missing value is not turned into one", function()
      local v = view({ connected = true, cellV = 0, lq = 0, current = 0 })
      t.assertEqual(v.cellV, "0.00")
      t.assertEqual(v.lq, "0%")
      t.assertEqual(v.current, "0.0A")
      t.assertEqual(v.packV, "--")
    end)
  end)

  t.describe("FPVDASH2 GPS", function()
    t.it("shows satellites and the military grid when chosen", function()
      run({ state = 1, gpsFormat = 2 }, function()
        for _, text in ipairs({ "SATS", "12", "MGRS", "32T LR", "3420 7766" }) do
          t.assertNotNil(shows(text), "missing: " .. text)
        end
      end)
    end)
    t.it("shows degrees and minutes by default", function()
      run({ state = 4 }, function()
        for _, text in ipairs({ "LAT S", "48°52.61'", "LON W", "123°23.60'" }) do
          t.assertNotNil(shows(text), "missing: " .. text)
        end
        t.assertNil(shows("MGRS"))
      end)
    end)
    t.it("disappears on a quad without GPS", function()
      for format = 1, 2 do
        run({ state = 5, gpsFormat = format }, function()
          for _, text in ipairs({ "SATS", "MGRS", "LAT", "LON" }) do t.assertNil(shows(text)) end
          t.assertNotNil(shows("CONNECTED"))
        end)
      end
    end)
    t.it("shows no position without telemetry", function()
      for format = 1, 2 do
        run({ state = 3, gpsFormat = format }, function(app)
          t.assertEqual(app.instance.view.grid[1], "--")
          t.assertEqual(app.instance.view.latText, "--")
          t.assertEqual(shows("SATS") ~= nil, true)
        end)
      end
    end)
    t.it("treats 0, 0 as no position yet", function()
      t.assertNil(view({ connected = true, gps = true, lat = 0, lon = 0 }).lat)
    end)
    t.it("carries 60 minutes into the next degree", function()
      local module = dofile(paths.ROOT_DIR .. "SCRIPTS/WIDGETS/FPVDASH2/view.lua")
      t.assertEqual(module.degreesMinutes(9.99999), "10°00.00'")
      t.assertEqual(module.degreesMinutes(-0.5), "0°30.00'")
    end)
    -- Expected values from the "mgrs" Python library (GEOTRANS).
    t.it("military grid matches a reference converter", function()
      local mgrs = dofile(paths.ROOT_DIR .. "SCRIPTS/WIDGETS/FPVDASH2/mgrs.lua")
      for _, c in ipairs({
        { 45.8326, 6.8652, "32T LR 3420 7766" },
        { 37.7, -122.5, "10S EG 4407 7264" },
        { -33.8568, 151.2153, "56H LH 3490 5228" },
        { 60.39, 5.32, "32V KN 9723 0051" },
        { 78.22, 15.65, "33X WG 1481 8300" },
        { 0.5, -0.5, "30N YF 7826 5531" },
      }) do
        local a, e, n = mgrs.convert(c[1], c[2])
        t.assertEqual(a .. " " .. e .. " " .. n, c[3])
      end
      t.assertNil(mgrs.convert(nil, nil))
      t.assertNil(mgrs.convert(89, 0))
    end)
  end)

  t.describe("FPVDASH2 ring", function()
    t.it("never ends where it starts, so a full ring isn't drawn empty", function()
      for _, volts in ipairs({ 3.3, 3.31, 3.75, 4.2, 4.35 }) do
        run({ state = 1 }, function(app)
          app.instance.view.cellFill = view({ connected = true, cellV = volts }).cellFill
          local arc = ui.find("arc")[1]
          local stop = arc.endAngle()
          t.assertTrue(stop >= 0 and stop < 360)
          t.assertEqual(arc.opacity() > 0, stop ~= 270, volts .. " V")
        end)
      end
    end)
  end)
end
