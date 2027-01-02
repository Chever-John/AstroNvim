---@type LazySpec
return {
  -- Treesitter git support
  {
    "AstroNvim/astrocore",
    opts = {
      treesitter = {
        ensure_installed = { "git_config", "gitcommit", "git_rebase", "gitignore", "gitattributes" },
      },
    },
  },
}
