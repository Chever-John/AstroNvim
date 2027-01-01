---@type LazySpec
return {
  "rcarriga/nvim-notify",
  opts = {
    timeout = 2000,
    -- Keep notification noise quiet by default; only show ERROR level notifications.
    level = vim.log.levels.ERROR,
  },
}

