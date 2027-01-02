---@type LazySpec
return {
  "rachartier/tiny-inline-diagnostic.nvim",
  event = "LspAttach",
  priority = 1000,
  specs = {
    {
      "AstroNvim/astrolsp",
      optional = true,
      opts = {
        diagnostics = {
          virtual_text = false,
        },
      },
    },
  },
  opts = {
    preset = "modern",
    options = {
      multilines = {
        enabled = true,
      },
      show_source = {
        enabled = true,
      },
    },
  },
  config = function(_, opts)
    require("tiny-inline-diagnostic").setup(opts)
    vim.diagnostic.config { virtual_text = false }
  end,
}
