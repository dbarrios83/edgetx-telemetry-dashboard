-- FPVDASH2 demo: sticks move correctly, and the demo only reads sticks.
return function(t, _, paths)
  local ui = dofile(paths.TESTS_DIR .. "lvgl_mock.lua")

  -- The gold colours add a small shine on top of each marker: it must stay on it.
  local function markers()
    local out = {}
    for _, o in ipairs(ui.find("circle")) do
      if o.pos then
        local x, y = o.pos()
        local under = out[#out]
        if under and o.radius < under.r then
          local dx, dy = x - under.x, y - under.y
          t.assertTrue(math.sqrt(dx * dx + dy * dy) + o.radius <= under.r, "shine outside its marker")
        else
          out[#out + 1] = { x = x, y = y, cx = o.x, cy = o.y, r = o.radius }
        end
      end
    end
    return out
  end

  local function boxes()
    local out = {}
    for _, o in ipairs(ui.find("rectangle")) do
      if o.filled and o.w == o.h and o.w > 40 then out[#out + 1] = o end
    end
    return out
  end

  t.describe("FPVDASH2 sticks", function()
    t.it("markers stay inside their box in all modes, screens and corners", function()
      for _, s in ipairs({ { 480, 272 }, { 480, 320 }, { 800, 480 } }) do
        for mode = 1, 4 do
          -- 1500 is past the end of travel, to check the limit.
          for _, k in ipairs({ -1500, -1024, 0, 1024, 1500 }) do
            local sticks = { ail = k, ele = -k, thr = k, rud = -k }
            for _, colors in ipairs({ 1, 3 }) do
              ui.run(paths, { w = s[1], h = s[2], stickMode = mode + 1, sticks = sticks, colors = colors }, function()
                local m, b = markers(), boxes()
                t.assertEqual(#m, 2)
                t.assertEqual(#b, 2)
                for i = 1, 2 do
                  t.assertTrue(m[i].x - m[i].r > b[i].x and m[i].x + m[i].r < b[i].x + b[i].w
                    and m[i].y - m[i].r > b[i].y and m[i].y + m[i].r < b[i].y + b[i].h, "marker outside box " .. i)
                end
              end)
            end
          end
        end
      end
    end)

    t.it("both boxes sit the same distance from the middle, centred sticks in the middle of them", function()
      for _, size in ipairs({ { 480, 272 }, { 480, 320 }, { 800, 480 } }) do
        ui.run(paths, { w = size[1], h = size[2] }, function()
          local b, m = boxes(), markers()
          t.assertEqual(b[1].x, size[1] - (b[2].x + b[2].w))
          for i = 1, 2 do
            t.assertEqual(m[i].x, b[i].x + b[i].w / 2)
            t.assertEqual(m[i].y, b[i].y + b[i].h / 2)
          end
        end)
      end
    end)

    -- Which box and direction each control moves, per stick mode.
    local MOVES = {
      { rud = "1x", ele = "1y", ail = "2x", thr = "2y" },
      { rud = "1x", thr = "1y", ail = "2x", ele = "2y" },
      { ail = "1x", ele = "1y", rud = "2x", thr = "2y" },
      { ail = "1x", thr = "1y", rud = "2x", ele = "2y" },
    }
    for mode, moves in ipairs(MOVES) do
      t.it("mode " .. mode .. " puts each control on the right stick", function()
        for name, where in pairs(moves) do
          ui.run(paths, { w = 480, h = 320, stickMode = mode + 1, sticks = { [name] = 1024 } }, function()
            for i, m in ipairs(markers()) do
              t.assertEqual(m.x > m.cx, where == i .. "x", name .. " sideways, box " .. i)
              t.assertEqual(m.y < m.cy, where == i .. "y", name .. " up, box " .. i)
            end
          end)
        end
      end)
    end

    t.it("Auto follows the radio, and an odd saved value counts as Auto", function()
      for _, option in ipairs({ 1, 0, -1 }) do
        ui.run(paths, { w = 480, h = 320, stickMode = option, radioMode = 3 }, function(app)
          t.assertEqual(app.instance.stickMode, 3)
        end)
      end
    end)

    t.it("markers follow the sticks without rebuilding the screen", function()
      local sticks = { ail = 0 }
      ui.run(paths, { w = 480, h = 320, sticks = sticks }, function(app)
        local objects, before = ui.objects, markers()[2].x
        sticks.ail = 1024
        app.widget.refresh(app.instance)
        t.assertTrue(markers()[2].x > before)
        t.assertEqual(ui.objects, objects)
      end)
    end)
  end)

  t.describe("FPVDASH2 boundary", function()
    t.it("demo reads the four sticks and nothing else", function()
      ui.run(paths, { w = 480, h = 320 }, function()
        for name in pairs(ui.sources) do
          t.assertTrue(name == "ail" or name == "ele" or name == "thr" or name == "rud", "reads " .. name)
        end
      end)
    end)

    t.it("only sends the ELRS module a request for its version", function()
      local files = paths.listFiles(paths.ROOT_DIR .. "SCRIPTS/WIDGETS/FPVDASH2/", "%.lua$")
      t.assertTrue(#files >= 10)
      for _, file in ipairs(files) do
        local code = paths.readFile(file)
        if not file:find("telemetry/elrs.lua", 1, true) then
          t.assertNil(code:find("crossfireTelemetry"), file .. " talks to the module")
        end
        for push in code:gmatch("crossfireTelemetryPush(%b())") do
          t.assertEqual(push, "(0x28, { 0x00, 0xEA })")
        end
        for _, call in ipairs({ "sportTelemetry", "ghostTelemetry", "accessTelemetry",
          "model%.set", "model%.insert", "model%.delete", "model%.reset", "setGlobalVariable", "setTelemetryValue", "setStickySwitch", "serialWrite", "io%.", "playFile", "playTone" }) do
          t.assertNil(code:find(call), file .. " uses " .. call)
        end
      end
    end)
  end)
end
