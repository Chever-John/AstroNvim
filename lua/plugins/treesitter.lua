-- AstroNvim v7 uses nvim-treesitter `main` branch managed by AstroCore (`opts.treesitter`).
-- The legacy Neovim 0.12 TSNode[] shim required for archived `master` is no longer needed.
---@type LazySpec
return {
  {
    "AstroNvim/astrocore",
    ---@type AstroCoreOpts
    opts = {
      treesitter = {
        highlight = true,
        indent = true,
        auto_install = true,
        ensure_installed = {
          "lua",
          "vim",
          "cpp",
          "go",
          "python",
        },
      },
    },
  },
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    optional = true,
    opts = function(_, opts)
      opts.ensure_installed = require("astrocore").list_insert_unique(opts.ensure_installed, { "tree-sitter-cli" })
    end,
  },
}
