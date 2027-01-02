---@type LazySpec
return {
  "stevearc/quicker.nvim",
  ft = "qf",
  lazy = true,
  specs = {
    {
      "AstroNvim/astrocore",
      opts = function(_, opts)
        local maps = opts.mappings
        maps.n["<Leader>xQ"] = {
          function()
            require("quicker").toggle()
          end,
          desc = "Quickfix List (Quicker)",
        }
        maps.n["<Leader>xL"] = {
          function()
            require("quicker").toggle { loclist = true }
          end,
          desc = "Location List (Quicker)",
        }
      end,
    },
  },
  opts = {
    keys = {
      {
        ">",
        function()
          require("quicker").expand { before = 2, after = 2, add_to_existing = true }
        end,
        desc = "Expand quickfix context",
      },
      {
        "<",
        function()
          require("quicker").collapse()
        end,
        desc = "Collapse quickfix context",
      },
    },
  },
}
