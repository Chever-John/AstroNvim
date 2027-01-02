---@type LazySpec
return {
  "folke/snacks.nvim",
  opts = {
    notifier = {
      enabled = true,
      timeout = 2000,
      -- Show WARN and ERROR notifications; lower levels remain available in <Leader>fn history.
      level = vim.log.levels.WARN,
    },
  },
}
