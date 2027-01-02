local utils = require "astrocore"
local set_mappings = utils.set_mappings

---@type LazySpec
return {
  {
    "AstroNvim/astrolsp",
    ---@type AstroLSPOpts
    opts = {
      ---@diagnostic disable: missing-fields
      config = {
        taplo = {
          settings = {
            evenBetterToml = { schema = { catalogs = { "https://www.schemastore.org/api/json/catalog.json" } } },
          },
          on_attach = function()
            set_mappings({
              n = {
                ["K"] = {
                  function()
                    if vim.fn.expand "%:t" == "Cargo.toml" then
                      local ok, crates = pcall(require, "crates")
                      if ok and crates.popup_available() then
                        crates.show_popup()
                        return
                      end
                    end
                    vim.lsp.buf.hover()
                  end,
                  desc = "Show Crate Documentation",
                },
              },
            }, { buffer = true })
          end,
        },
      },
    },
  },
  {
    "AstroNvim/astrocore",
    opts = {
      treesitter = { ensure_installed = { "toml" } },
    },
  },
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    optional = true,
    opts = function(_, opts)
      opts.ensure_installed = require("astrocore").list_insert_unique(opts.ensure_installed, { "taplo" })
    end,
  },
  {
    "stevearc/conform.nvim",
    optional = true,
    opts = {
      formatters_by_ft = {
        toml = { "taplo" },
      },
    },
  },
}
