---@type LazySpec
return {
  "emrearmagan/atlas.nvim",
  cmd = "Atlas",
  lazy = true,
  specs = {
    {
      "AstroNvim/astrocore",
      opts = function(_, opts)
        local maps = opts.mappings
        maps.n["<Leader>ga"] = { "<Cmd>Atlas<CR>", desc = "Atlas" }
        maps.n["<Leader>gR"] = { "<Cmd>Atlas review<CR>", desc = "Atlas review" }
      end,
    },
  },
  opts = {
    ui = {
      picker = {
        backend = "snacks",
      },
    },
    pulls = {
      diff = {
        open_cmd = "auto",
      },
    },
  },
}
