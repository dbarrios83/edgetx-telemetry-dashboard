-- FPVDASH2 with the colours of the radio's EdgeTX theme.
return function(t, _, paths)
  local ui = dofile(paths.TESTS_DIR .. "lvgl_mock.lua")
  local radio = dofile(paths.ROOT_DIR .. "SCRIPTS/WIDGETS/FPVDASH2/radio_theme.lua")

  local function theme(bar, line, page, panel, focus)
    return { SECONDARY1 = bar, SECONDARY2 = line, SECONDARY3 = page, PRIMARY2 = panel, FOCUS = focus }
  end

  local THEMES = {
    ["EdgeTX blue"] = theme(0x125E99, 0xB6E0F2, 0xE4EEF2, 0xFFFFFF, 0x14A1E5),
    ["all black"] = theme(0, 0, 0, 0, 0),
    ["all white"] = theme(0xFFFFFF, 0xFFFFFF, 0xFFFFFF, 0xFFFFFF, 0xFFFFFF),
    ["all grey"] = theme(0x808080, 0x808080, 0x808080, 0x808080, 0x808080),
    ["pink"] = theme(0xD6386B, 0xFF5C7D, 0xFFF9F9, 0xFF98AF, 0xFF98AF),
    ["orange and red"] = theme(0xB54500, 0xFF8C28, 0xA8001C, 0xFF6464, 0xB54500),
    ["green"] = theme(0x007A4D, 0x3CCB7F, 0x007A4D, 0x3CCB7F, 0x007A4D),
  }

  t.describe("FPVDASH2 EdgeTX theme colours", function()
    for name, colors in pairs(THEMES) do
      t.it("everything can be read on " .. name, function()
        ui.run(paths, { w = 480, h = 320, colors = 5, radioTheme = colors }, function(app)
          local c = app.instance.theme.colors
          for _, key in ipairs({ "text", "caption", "ok", "warn", "bad" }) do
            t.assertTrue(radio.contrast(c[key], c.panel) >= 4.5, key .. " is too faint")
          end
          t.assertTrue(radio.contrast(c.ink, c.bar) >= 4.5, "header text is too faint")
          t.assertTrue(radio.contrast(c.accent, c.well) >= 2, "stick dot is too faint")
          t.assertTrue(radio.contrast(c.border, c.panel) >= 1.4, "panel line is too faint")
        end)
      end)
    end

    t.it("uses the theme's own colours where they can be read", function()
      ui.run(paths, { w = 480, h = 320, colors = 5, radioTheme = THEMES["EdgeTX blue"] }, function(app)
        local c = app.instance.theme.colors
        t.assertEqual(c.panel, 0xFFFFFF)
        t.assertEqual(c.text, 0)
        t.assertEqual(c.ink, 0xFFFFFF)
        t.assertTrue(radio.contrast(c.bar, 0x125E99) < 1.1)
      end)
    end)

    t.it("follows a new radio theme within a second, and only rebuilds then", function()
      ui.run(paths, { w = 480, h = 320, colors = 5, radioTheme = THEMES["EdgeTX blue"] }, function(app)
        ui.time = 200
        app.widget.refresh(app.instance)
        local objects = ui.objects
        ui.radioTheme = THEMES["all black"]
        ui.time = 250
        app.widget.refresh(app.instance)
        t.assertEqual(ui.objects, objects)
        ui.time = 300
        app.widget.refresh(app.instance)
        t.assertTrue(ui.objects ~= objects)
        t.assertEqual(app.instance.theme.colors.panel, 0)
        objects = ui.objects
        ui.time = 500
        app.widget.refresh(app.instance)
        t.assertEqual(ui.objects, objects)
      end)
    end)

    t.it("other colours ignore the radio theme, and Black and gold is used when EdgeTX gives none", function()
      for canvas, o in pairs({ [0xDCE4EA] = { colors = 1, radioTheme = THEMES["pink"] }, [0x181818] = { colors = 5 } }) do
        o.w, o.h = 480, 320
        ui.run(paths, o, function(app)
          t.assertEqual(app.instance.theme.colors.canvas, canvas)
          t.assertNil(app.instance.radioKey)
        end)
      end
    end)
  end)
end
