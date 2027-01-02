---@type LazySpec
return {
  "stevearc/oil.nvim",
  cmd = "Oil",
  lazy = true,
  dependencies = { "echasnovski/mini.icons" },
  specs = {
    {
      "AstroNvim/astrocore",
      opts = function(_, opts)
        opts.mappings.n["-"] = { "<Cmd>Oil<CR>", desc = "Open parent directory (Oil)" }
      end,
    },
  },
  opts = {
    default_file_explorer = false,
    view_options = {
      show_hidden = true,
    },
    keymaps = {
      ["q"] = "actions.close",
    },
  },
}
