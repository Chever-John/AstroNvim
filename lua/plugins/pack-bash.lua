---@type LazySpec
return {
  {
    "AstroNvim/astrocore",
    opts = {
      treesitter = { ensure_installed = { "bash" } },
    },
  },
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    optional = true,
    opts = function(_, opts)
      opts.ensure_installed = require("astrocore").list_insert_unique(
        opts.ensure_installed,
        { "bash-language-server", "shellcheck", "shfmt", "bash-debug-adapter" }
      )
    end,
  },
  {
    "stevearc/conform.nvim",
    optional = true,
    opts = {
      formatters_by_ft = {
        sh = { "shfmt" },
      },
    },
  },
  -- shellcheck is executed natively by bash-language-server (default shellcheckPath = "shellcheck");
  -- registering it in nvim-lint as well emits duplicate diagnostics.
}
