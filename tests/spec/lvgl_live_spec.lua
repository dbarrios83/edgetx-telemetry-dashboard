-- FPVDASH2 with real telemetry.
return function(t, mock, paths)
  local ui = dofile(paths.TESTS_DIR .. "lvgl_mock.lua")
  local ROOT = paths.ROOT_DIR .. "SCRIPTS/WIDGETS/FPVDASH2/"

  -- The current widget's telemetry tests, run on the copies in FPVDASH2.
  local copies = setmetatable({ loadWidgetModule = function(name)
    if name == "telemetry/read.lua" then
      return loadfile(ROOT .. name)(loadfile(ROOT .. "telemetry/battery.lua")())
    end
    return loadfile(ROOT .. name)()
  end }, { __index = paths })
  local named = setmetatable({ describe = function(name, fn) t.describe("FPVDASH2 " .. name, fn) end }, { __index = t })
  for _, spec in ipairs({ "read_spec", "battery_spec", "elrs_spec" }) do
    dofile(paths.SPEC_DIR .. spec .. ".lua")(named, mock, copies)
  end

  local function quad(changes)
    local sensors = { RxBt = 23.1, ["1RSS"] = -72, ["2RSS"] = -75, RQly = 97, TQly = 91, RSNR = 0, RFMD = 7, TPWR = 100,
      Curr = 32, Capa = 1000, FM = "ANGL", Sats = 12, GPS = { lat = 45.8326, lon = 6.8652 } }
    for name, value in pairs(changes or {}) do sensors[name] = value end
    return { sensors = sensors, elrs = { 3, 5, 3 }, model = "Test Quad", timers = { 61, -5, 6000 }, volts = 7.9 }
  end

  local function run(radio, fn, o)
    o = o or {}
    o.w, o.h, o.state, o.radio = o.w or 480, o.h or 320, "off", radio
    ui.run(paths, o, function(app)
      app.widget.refresh(app.instance)
      fn(app)
    end)
  end

  local function shows(text)
    for _, l in ipairs(ui.labels()) do
      if l.text == text then return l end
    end
  end

  local function showsAll(...)
    for _, text in ipairs({ ... }) do t.assertNotNil(shows(text), "missing: " .. text) end
  end

  t.describe("FPVDASH2 real values", function()
    t.it("shows every value, and no DEMO tag", function()
      run(quad(), function()
        showsAll("Test Quad", "22 Dec  14:05", "7.9V", "CONNECTED", "3.85", "23.1V", "6S", "32.0A", "1000mAh", "97%", "-72dBm",
          "250Hz", "100mW", "ANGL", "0dB", "91%", "12", "45\194\17649.96'", "6\194\17651.91'", "01:01", "00:00", "100:00")
        t.assertNil(shows("DEMO"))
      end)
    end)

    t.it("shows the versions, also without telemetry", function()
      local radio = quad()
      run(radio, function(app)
        ui.time = 200
        app.widget.refresh(app.instance)
        showsAll("ELRS 3.5.3   EDGETX 2.12.2")
        radio.streaming = false
        app.widget.refresh(app.instance)
        showsAll("NO TELEMETRY", "ELRS 3.5.3   EDGETX 2.12.2")
        for _, text in ipairs({ "97%", "91%", "23.1V", "3.85", "ANGL", "12" }) do t.assertNil(shows(text), "still shows " .. text) end
      end)
    end)

    t.it("shows -- for a sensor that never arrived, or stopped, never a 0 or the old value", function()
      local radio = quad({ Curr = "never" })
      radio.old = { RxBt = true, TQly = true }
      run(radio, function(app)
        local v = app.instance.view
        t.assertEqual(v.current, "--")
        t.assertEqual(v.packV, "--")
        t.assertEqual(v.cellV, "--")
        t.assertEqual(v.downlink, "--")
        t.assertEqual(v.lq, "97%")
      end)
    end)

    t.it("a pack voltage that stops isn't replaced by another sensor", function()
      local radio = quad({ VFAS = 23.1, RxBt = 5 })
      radio.old = {}
      run(radio, function(app)
        local function pack()
          app.widget.refresh(app.instance)
          return app.instance.view.packV
        end
        t.assertEqual(pack(), "23.1V")
        radio.old.VFAS = true
        t.assertEqual(pack(), "--")
        t.assertEqual(app.instance.view.cellV, "--")
        radio.old.VFAS = nil
        t.assertEqual(pack(), "23.1V")
        -- After a lost link it may be another quad, that only sends RxBt.
        radio.old.VFAS, radio.streaming = true, false
        radio.sensors.RQly, radio.sensors.TPWR, radio.sensors.RFMD = 0, 0, 0
        pack()
        ui.time = ui.time + 1000
        pack()
        radio.streaming, radio.sensors.RxBt = true, 16.4
        t.assertEqual(pack(), "16.4V")
      end)
    end)

    t.it("a better pack voltage sensor takes over when it arrives later", function()
      local radio = quad({ VFAS = "never", RxBt = 5 })
      run(radio, function(app)
        t.assertEqual(app.instance.view.packV, "5.0V")
        radio.sensors.VFAS = 23.1
        app.widget.refresh(app.instance)
        t.assertEqual(app.instance.view.packV, "23.1V")
      end)
      -- The cells are counted again too: 5 V looked like 2S.
      radio = quad({ VFAS = "never", RxBt = 5 })
      run(radio, function(app)
        t.assertEqual(app.instance.view.cells, "2S")
        radio.sensors.VFAS = 4.1
        app.widget.refresh(app.instance)
        t.assertEqual(app.instance.view.cells, "1S")
        t.assertEqual(app.instance.view.cellV, "4.10")
      end)
    end)

    t.it("notices another pack connected while the widget is hidden or in demo mode", function()
      for _, demo in ipairs({ false, true }) do
        local radio = quad({ RxBt = 25.2 })
        run(radio, function(app)
          t.assertEqual(app.instance.view.cells, "6S")
          local step = app.widget.background
          if demo then
            app.options.demoState = 2
            app.widget.update(app.instance, app.options)
            step = app.widget.refresh
          end
          local lq, power, rate = radio.sensors.RQly, radio.sensors.TPWR, radio.sensors.RFMD
          radio.streaming, radio.sensors.RQly, radio.sensors.TPWR, radio.sensors.RFMD = false, 0, 0, 0
          step(app.instance)
          ui.time = ui.time + 1000
          step(app.instance)
          radio.streaming, radio.sensors.RQly, radio.sensors.TPWR, radio.sensors.RFMD = true, lq, power, rate
          radio.sensors.RxBt = 16.8
          step(app.instance)
          app.options.demoState = 1
          app.widget.update(app.instance, app.options)
          t.assertEqual(app.instance.view.cells, "4S")
          t.assertEqual(app.instance.view.cellV, "4.20")
        end)
      end
    end)

    t.it("a drained pack keeps its cell count over a short dropout, not over a long one", function()
      for wait, cells in pairs({ [900] = "6S", [1000] = "5S" }) do
        local radio = quad({ RxBt = 24 })
        run(radio, function(app)
          radio.sensors.RxBt = 21
          local saved = { radio.sensors.RQly, radio.sensors.TPWR, radio.sensors.RFMD }
          radio.streaming, radio.sensors.RQly, radio.sensors.TPWR, radio.sensors.RFMD = false, 0, 0, 0
          app.widget.refresh(app.instance)
          t.assertEqual(app.instance.view.cells, "--")
          ui.time = ui.time + wait
          radio.streaming, radio.sensors.RQly, radio.sensors.TPWR, radio.sensors.RFMD = true, saved[1], saved[2], saved[3]
          app.widget.refresh(app.instance)
          t.assertEqual(app.instance.view.cells, cells)
        end)
      end
    end)

    -- Flies on VFAS, loses the link for 5 seconds, and connects again
    -- without VFAS. `track` is the function that runs meanwhile.
    local function reconnectWithoutVfas(rxbt, fn, track)
      local radio = quad({ VFAS = 24, RxBt = rxbt })
      radio.old = {}
      run(radio, function(app)
        local function wait(ticks)
          for _ = 1, ticks / 50 do
            ui.time = ui.time + 50
            app.widget[track or "refresh"](app.instance)
          end
          app.widget.refresh(app.instance)
        end
        t.assertEqual(app.instance.view.cells, "6S")
        local saved = { radio.sensors.RQly, radio.sensors.TPWR, radio.sensors.RFMD }
        radio.streaming, radio.sensors.RQly, radio.sensors.TPWR, radio.sensors.RFMD = false, 0, 0, 0
        wait(500)
        t.assertEqual(app.instance.view.status, "NO TELEMETRY")
        radio.old.VFAS = true
        radio.streaming, radio.sensors.RQly, radio.sensors.TPWR, radio.sensors.RFMD = true, saved[1], saved[2], saved[3]
        fn(app.instance.view, radio, wait)
      end)
    end

    t.it("another quad connected within 10 seconds can use another voltage sensor", function()
      for _, track in ipairs({ "refresh", "background" }) do
        reconnectWithoutVfas(16, function(v, _, wait)
          wait(600)
          t.assertEqual(v.packV, "16.0V")
          t.assertEqual(v.cells, "4S")
        end, track)
      end
    end)

    t.it("a voltage that comes back late after a dropout keeps the cell count", function()
      reconnectWithoutVfas(5, function(v, radio, wait)
        wait(300)
        t.assertEqual(v.packV, "--") -- not the receiver's 5 V
        radio.old.VFAS, radio.sensors.VFAS = nil, 21
        wait(600)
        t.assertEqual(v.packV, "21.0V")
        t.assertEqual(v.cells, "6S")
        -- From here on, it's this quad's sensor again.
        radio.old.VFAS = true
        wait(2000)
        t.assertEqual(v.packV, "--")
      end)
    end)

    t.it("follows sensors that got another ID after a new discovery", function()
      local radio = quad({ RxBt = 23.1, Capa = 900 })
      run(radio, function(app)
        local ids = { RxBt = "Capa", Capa = "RxBt" }
        local info = getFieldInfo
        getFieldInfo = function(name) return info(name) and { id = ids[name] or name } end -- luacheck: ignore 121
        radio.sensors.RxBt, radio.sensors.Capa = 900, 23.1 -- the slots changed places
        app.widget.refresh(app.instance)
        t.assertEqual(app.instance.view.packV, "900.0V")
        for _ = 1, 90 do app.widget.refresh(app.instance) end
        t.assertEqual(app.instance.view.packV, "23.1V")
        t.assertEqual(app.instance.view.cells, "6S")
        t.assertEqual(app.instance.view.used, "900mAh")
      end)
    end)

    t.it("doesn't show the downlink's signal as RSSI", function()
      local radio = quad({ TRSS = -60 })
      radio.sensors["1RSS"], radio.sensors["2RSS"] = nil, nil
      run(radio, function(app) t.assertEqual(app.instance.view.rssi, "--") end)
    end)

    t.it("knows a radio with a one-cell battery", function()
      for volts, want in pairs({ [4.2] = "ok", [3.6] = "warn", [3.5] = "bad" }) do
        local radio = quad()
        radio.volts, radio.fullVolts = volts, 4.3
        run(radio, function(app)
          t.assertEqual(app.instance.view.radioLevel, want)
          t.assertEqual(app.instance.view.radioV, string.format("%.1fV", volts))
        end)
      end
      run(quad(), function(app) t.assertEqual(app.instance.view.radioLevel, "ok") end)
    end)

    t.it("Auto follows the radio's stick mode without rebuilding", function()
      run(quad(), function(app)
        t.assertEqual(app.instance.stickMode, 2)
        getStickMode = function() return 1 end -- luacheck: ignore 121
        app.widget.refresh(app.instance)
        t.assertEqual(app.instance.stickMode, 1)
      end)
    end)

    t.it("shortens a flight mode name that doesn't fit", function()
      for _, size in ipairs({ { 480, 272 }, { 480, 320 }, { 800, 480 } }) do
        run(quad({ FM = "GUIDED_NOGPS_LONG" }), function(app)
          local found
          for _, l in ipairs(ui.labels()) do
            if l.text:find("^GUI") then found = l end
          end
          t.assertTrue(found.w <= found.room, found.text .. " is too wide")
        end, { w = size[1], h = size[2] })
      end
      run(quad(), function() showsAll("ANGL") end)
    end)

    t.it("sends and takes no ELRS messages while hidden", function()
      local radio = quad()
      radio.elrs = nil
      run(radio, function(app)
        local pops, sent, pop = 0, #ui.sent, crossfireTelemetryPop
        crossfireTelemetryPop = function() pops = pops + 1 return pop() end -- luacheck: ignore 121
        for _ = 1, 10 do
          ui.time = ui.time + 100
          app.widget.background(app.instance)
        end
        crossfireTelemetryPop = pop -- luacheck: ignore 121
        t.assertEqual(pops, 0)
        t.assertEqual(#ui.sent, sent)
      end)
    end)

    t.it("the radio's flight mode shows only when the model has no flight mode sensor", function()
      local radio = quad()
      radio.old, radio.flightMode = {}, "Normal"
      run(radio, function(app)
        local function mode()
          app.widget.refresh(app.instance)
          return app.instance.view.mode
        end
        t.assertEqual(mode(), "ANGL")
        radio.old.FM = true
        t.assertEqual(mode(), "--")
      end)
      radio.old, radio.sensors.FM = nil, nil
      run(radio, function(app) t.assertEqual(app.instance.view.mode, "Normal") end)
    end)

    t.it("without LVGL it offers no options and says which EdgeTX it needs", function()
      local texts, saved = {}, {}
      for name, value in pairs({ lvgl = false, SMLSIZE = 0, WHITE = 0, BLACK = 0, lcd = {
        drawFilledRectangle = function() end, drawText = function(_, _, text) texts[#texts + 1] = text end } }) do
        saved[name] = { _G[name] }
        _G[name] = value or nil
      end
      local ok, err = pcall(function()
        local widget = loadfile(ROOT .. "main.lua")()
        t.assertNil(next(widget.options))
        t.assertNil(widget.useLvgl)
        local instance = widget.create({ x = 0, y = 0, w = 200, h = 100 }, {})
        widget.update(instance, {})
        widget.refresh(instance)
      end)
      for name, value in pairs(saved) do _G[name] = value[1] end
      if not ok then error(err, 0) end
      t.assertEqual(table.concat(texts, " "), "FPVDASH 2 needs EdgeTX 2.12 or later")
    end)

    t.it("doesn't show downlink quality as link quality", function()
      local radio = quad()
      radio.sensors.RQly = nil
      run(radio, function(app)
        t.assertEqual(app.instance.view.lq, "--")
        t.assertEqual(app.instance.view.downlink, "91%")
      end)
    end)

    t.it("packet rate waits for the ELRS version", function()
      local radio = quad()
      radio.elrs = nil
      run(radio, function(app)
        t.assertEqual(app.instance.view.rate, "--")
        showsAll("ELRS --   EDGETX 2.12.2")
        t.assertEqual(ui.sent[1], nil)
        ui.time = 200
        app.widget.refresh(app.instance)
        t.assertEqual(ui.sent[1], 0x28)
      end)
    end)

    t.it("GPS shows only when this quad sends it", function()
      run(quad({ Sats = 0, GPS = { lat = 0, lon = 0 } }), function(app)
        showsAll("SATS", "0", "LAT", "LON")
        t.assertEqual(app.instance.view.satsLevel, "bad")
      end)
      -- In the model from another quad: never arrived, or stopped.
      run(quad({ Sats = "never", GPS = "never" }), function() t.assertNil(shows("SATS")) end)
      local radio = quad()
      radio.old = { Sats = true, GPS = true }
      run(radio, function() t.assertNil(shows("SATS")) end)
    end)

    t.it("two widgets don't share the cell count", function()
      run(quad(), function(app)
        local other = app.widget.create({ x = 0, y = 0, w = 480, h = 320 }, app.options, ROOT)
        app.widget.update(other, app.options)
        t.assertTrue(other.live.session ~= app.instance.live.session)
        t.assertTrue(other.live.elrsState ~= app.instance.live.elrsState)
      end)
    end)

    t.it("a bare model with no sensors works on every screen", function()
      for _, s in ipairs({ { 480, 272 }, { 480, 320 }, { 800, 480 } }) do
        run({ streaming = false }, function() showsAll("MODEL", "NO TELEMETRY") end, { w = s[1], h = s[2] })
      end
    end)

    t.it("follows a new model name and the clock without rebuilding", function()
      local radio = quad()
      run(radio, function(app)
        local objects = ui.objects
        radio.model, ui.time = "Other Quad", 200
        app.widget.refresh(app.instance)
        showsAll("Other Quad")
        t.assertEqual(ui.objects, objects)
      end)
    end)

    t.it("an odd saved demo value means real values", function()
      run(quad(), function(app)
        for _, odd in ipairs({ 0, -1, 99, "2" }) do
          app.options.demoState = odd
          app.widget.update(app.instance, app.options)
          t.assertNil(shows("DEMO"))
          t.assertNil(shows("Demo Quad"))
        end
        app.options.demoState = nil
        app.widget.update(app.instance, app.options)
        t.assertNil(shows("DEMO"))
      end)
    end)

    t.it("transparency is off by default and never hides a panel", function()
      run(quad(), function(app)
        t.assertEqual(ui.objects[1].opacity, 255)
        for level = 2, 4 do
          app.options.transpLvl = level
          app.widget.update(app.instance, app.options)
          t.assertTrue(ui.objects[1].opacity < 255)
          t.assertTrue(app.instance.theme.opacity.panel >= 190)
        end
      end)
    end)
  end)

  t.describe("FPVDASH2 shared telemetry files", function()
    for _, name in ipairs({ "battery", "elrs" }) do
      t.it(name .. ".lua is the same as in the current widget", function()
        t.assertEqual(paths.readFile(ROOT .. "telemetry/" .. name .. ".lua"), paths.readFile(paths.widget("telemetry/" .. name .. ".lua")))
      end)
    end
  end)
end
