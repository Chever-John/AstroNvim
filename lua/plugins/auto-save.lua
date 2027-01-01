local autoformat_save_depth = 0
local old_autoformat = nil
local old_autoformat_buffers = {}

---@type LazySpec
return {
  "chaozwn/auto-save.nvim",
  dependencies = {
    "AstroNvim/astrocore",
    opts = {
      autocmds = {
        autoformat_toggle = {
          -- Disable autoformat before saving
          {
            event = "User",
            desc = "Disable autoformat before saving",
            pattern = "AutoSaveWritePre",
            callback = function()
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
            end,
          },
          -- Re-enable autoformat after saving
          {
            event = "User",
            desc = "Re-enable autoformat after saving",
            pattern = "AutoSaveWritePost",
            callback = function()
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
            end,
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

