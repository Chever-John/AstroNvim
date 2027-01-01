local M = {}

function M.get()
  local wins = vim.tbl_filter(function(win)
    return vim.bo[vim.api.nvim_win_get_buf(win)].filetype ~= "sidekick_terminal"
  end, vim.api.nvim_list_wins())
  table.sort(wins, function(a, b)
    return (vim.w[a].sidekick_visit or 0) > (vim.w[b].sidekick_visit or 0)
  end)

  local win = wins[1] or vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_win_get_buf(win)
  local cursor = vim.api.nvim_win_get_cursor(win)
  -- getcwd(win) cannot resolve a window in another tab without its tab number;
  -- pass 0 inside nvim_win_call so getcwd queries the target window rather than the caller.
  local cwd = vim.api.nvim_win_call(win, function()
    return vim.fn.getcwd(0)
  end)
  return {
    win = win,
    buf = buf,
    cwd = vim.fs.normalize(cwd),
    row = cursor[1],
    col = cursor[2] + 1,
    range = require("sidekick.cli.context").selection(buf),
  }
end

return M
