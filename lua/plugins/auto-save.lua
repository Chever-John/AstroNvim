local autoformat_save_depth = 0
local old_autoformat = nil
local old_autoformat_buffers = {}

local function disable_autoformat()
  if vim.g.auto_save_abort == true then
    return
  end
  if autoformat_save_depth == 0 then
    -- Save global autoformat status only on the outermost write
    old_autoformat = vim.g.autoformat
    vim.g.autoformat = false
    old_autoformat_buffers = {}
    -- Disable all manually enabled buffers
    for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
      if vim.b[bufnr].autoformat then
        table.insert(old_autoformat_buffers, bufnr)
        vim.b[bufnr].autoformat = false
      end
    end
  end
  autoformat_save_depth = autoformat_save_depth + 1
end

local function restore_autoformat()
  if autoformat_save_depth <= 0 then
    return
  end
  autoformat_save_depth = autoformat_save_depth - 1
  if autoformat_save_depth > 0 then
    return
  end
  -- Restore global autoformat status
  vim.g.autoformat = old_autoformat
  old_autoformat = nil
  -- Re-enable all manually enabled buffers that are still valid
  for _, bufnr in ipairs(old_autoformat_buffers) do
    if vim.api.nvim_buf_is_valid(bufnr) then
      vim.b[bufnr].autoformat = true
    end
  end
  old_autoformat_buffers = {}
end

---@type LazySpec
return {
  "chaozwn/auto-save.nvim",
  specs = {
    {
      "AstroNvim/astrocore",
      opts = {
        autocmds = {
          autoformat_toggle = {
            -- Compatibility hooks for forks that emit User AutoSaveWritePre/Post
            {
              event = "User",
              desc = "Disable autoformat before saving",
              pattern = "AutoSaveWritePre",
              callback = disable_autoformat,
            },
            {
              event = "User",
              desc = "Re-enable autoformat after saving",
              pattern = "AutoSaveWritePost",
              callback = restore_autoformat,
            },
          },
        },
      },
    },
  },
  event = { "User AstroFile", "InsertEnter" },
  opts = {
    debounce_delay = 3000,
    print_enabled = false,
    trigger_events = { "TextChanged" },
    callbacks = {
      before_saving = disable_autoformat,
      after_saving = restore_autoformat,
    },
    condition = function(buf)
      local fn = vim.fn
      local utils = require "auto-save.utils.data"

      if fn.getbufvar(buf, "&modifiable") == 1 and utils.not_in(fn.getbufvar(buf, "&filetype"), {}) then
        -- check weather not in normal mode
        if fn.mode() ~= "n" then
          return false
        else
          return true
        end
      end
      return false -- can't save
    end,
  },
}

