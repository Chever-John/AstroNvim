---@type LazySpec
return {
  "esmuellert/codediff.nvim",
  cmd = "CodeDiff",
  lazy = true,
  specs = {
    {
      "AstroNvim/astrocore",
      opts = function(_, opts)
        local maps = opts.mappings
        maps.n["<Leader>gD"] = { "<Cmd>CodeDiff<CR>", desc = "CodeDiff live review" }
        maps.n["<Leader>gL"] = { "<Cmd>CodeDiff history<CR>", desc = "CodeDiff history" }
      end,
    },
  },
  opts = {},
}
