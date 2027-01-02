---@type LazySpec
return {
  "aaronik/treewalker.nvim",
  cmd = "Treewalker",
  lazy = true,
  specs = {
    {
      "AstroNvim/astrocore",
      opts = function(_, opts)
        local maps = opts.mappings
        maps.n["<M-k>"] = { "<Cmd>Treewalker Up<CR>", desc = "Treewalker up" }
        maps.n["<M-j>"] = { "<Cmd>Treewalker Down<CR>", desc = "Treewalker down" }
        maps.n["<M-h>"] = { "<Cmd>Treewalker Left<CR>", desc = "Treewalker left" }
        maps.n["<M-l>"] = { "<Cmd>Treewalker Right<CR>", desc = "Treewalker right" }
        maps.x["<M-k>"] = { "<Cmd>Treewalker Up<CR>", desc = "Treewalker up" }
        maps.x["<M-j>"] = { "<Cmd>Treewalker Down<CR>", desc = "Treewalker down" }
        maps.x["<M-h>"] = { "<Cmd>Treewalker Left<CR>", desc = "Treewalker left" }
        maps.x["<M-l>"] = { "<Cmd>Treewalker Right<CR>", desc = "Treewalker right" }
        maps.n["<M-K>"] = { "<Cmd>Treewalker SwapUp<CR>", desc = "Treewalker swap up" }
        maps.n["<M-J>"] = { "<Cmd>Treewalker SwapDown<CR>", desc = "Treewalker swap down" }
        maps.n["<M-H>"] = { "<Cmd>Treewalker SwapLeft<CR>", desc = "Treewalker swap left" }
        maps.n["<M-L>"] = { "<Cmd>Treewalker SwapRight<CR>", desc = "Treewalker swap right" }
      end,
    },
  },
  opts = {
    highlight = true,
    highlight_duration = 250,
  },
}
