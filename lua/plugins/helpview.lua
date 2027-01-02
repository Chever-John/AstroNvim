return {
  "OXY2DEV/helpview.nvim",
  ft = "help",
  specs = {
    {
      "AstroNvim/astrocore",
      opts = {
        treesitter = { ensure_installed = { "vimdoc" } },
      },
    },
  },
}
