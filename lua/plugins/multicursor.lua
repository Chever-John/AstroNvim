---@type LazySpec
return {
  "jake-stewart/multicursor.nvim",
  branch = "1.0",
  lazy = true,
  specs = {
    {
      "AstroNvim/astrocore",
      opts = function(_, opts)
        local maps = opts.mappings
        local prefix = "<Leader>M"
        maps.n[prefix] = { desc = "Multicursor" }
        maps.x[prefix] = { desc = "Multicursor" }

        maps.n["<C-n>"] = {
          function()
            require("multicursor-nvim").matchAddCursor(1)
          end,
          desc = "Add cursor at next match",
        }
        maps.x["<C-n>"] = {
          function()
            require("multicursor-nvim").matchAddCursor(1)
          end,
          desc = "Add cursor at next match",
        }
        maps.n[prefix .. "k"] = {
          function()
            require("multicursor-nvim").lineAddCursor(-1)
          end,
          desc = "Add cursor above",
        }
        maps.n[prefix .. "j"] = {
          function()
            require("multicursor-nvim").lineAddCursor(1)
          end,
          desc = "Add cursor below",
        }
        maps.n[prefix .. "n"] = {
          function()
            require("multicursor-nvim").matchAddCursor(1)
          end,
          desc = "Add cursor at next match",
        }
        maps.n[prefix .. "p"] = {
          function()
            require("multicursor-nvim").matchAddCursor(-1)
          end,
          desc = "Add cursor at previous match",
        }
        maps.n[prefix .. "x"] = {
          function()
            require("multicursor-nvim").matchSkipCursor(1)
          end,
          desc = "Skip next match",
        }
        maps.n[prefix .. "a"] = {
          function()
            require("multicursor-nvim").matchAllAddCursors()
          end,
          desc = "Add cursors at all matches",
        }
        maps.x[prefix .. "a"] = {
          function()
            require("multicursor-nvim").matchAllAddCursors()
          end,
          desc = "Add cursors at all matches",
        }
        maps.n[prefix .. "t"] = {
          function()
            require("multicursor-nvim").toggleCursor()
          end,
          desc = "Toggle cursor",
        }
      end,
    },
  },
  config = function()
    local mc = require "multicursor-nvim"
    mc.setup()

    mc.addKeymapLayer(function(layerSet)
      layerSet({ "n", "x" }, "<Left>", mc.prevCursor)
      layerSet({ "n", "x" }, "<Right>", mc.nextCursor)
      layerSet({ "n", "x" }, "<Leader>x", mc.deleteCursor)
      layerSet("n", "<Esc>", function()
        if not mc.cursorsEnabled() then
          mc.enableCursors()
        else
          mc.clearCursors()
        end
      end)
    end)

    local hl = vim.api.nvim_set_hl
    hl(0, "MultiCursorCursor", { reverse = true })
    hl(0, "MultiCursorVisual", { link = "Visual" })
    hl(0, "MultiCursorSign", { link = "SignColumn" })
    hl(0, "MultiCursorMatchPreview", { link = "Search" })
    hl(0, "MultiCursorDisabledCursor", { reverse = true })
    hl(0, "MultiCursorDisabledVisual", { link = "Visual" })
    hl(0, "MultiCursorDisabledSign", { link = "SignColumn" })
  end,
}
