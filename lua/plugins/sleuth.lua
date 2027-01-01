---@type LazySpec
return {
  "tpope/vim-sleuth",
  init = function()
    -- Tab characters do not encode a display width; keep Go at four columns.
    vim.g.sleuth_go_heuristics = 0
    vim.g.sleuth_go_defaults = "tabstop=4 shiftwidth=4 noexpandtab"
  end,
}
