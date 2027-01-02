---@type LazySpec
return {
  {
    "folke/snacks.nvim",
    opts = {
      notifier = {
        enabled = true,
        timeout = 2000,
        -- Show WARN and ERROR notifications; lower levels remain available in <Leader>fn history.
        level = vim.log.levels.WARN,
      },
      scratch = { enabled = true },
      gitbrowse = { enabled = true },
      picker = { enabled = true, ui_select = true },
    },
    specs = {
      {
        "AstroNvim/astrocore",
        opts = function(_, opts)
          local maps = opts.mappings
          -- AstroNvim v7 built-in snacks.lua already maps <Leader>go (n/x) for gitbrowse
          -- and <Leader>ff/fF/fw/fW/fb/fh/fk to Snacks.picker.
          maps.n["<Leader>."] = {
            function()
              require("snacks").scratch()
            end,
            desc = "Toggle Scratch Buffer",
          }
          maps.n["<Leader>f."] = {
            function()
              require("snacks").scratch.select()
            end,
            desc = "Select Scratch Buffer",
          }
        end,
      },
    },
  },
  {
    "folke/which-key.nvim",
    optional = true,
    opts = {
      preset = "helix",
    },
  },
}
