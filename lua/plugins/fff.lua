---@type LazySpec
return {
  "dmtrKovalenko/fff",
  lazy = true,
  build = function()
    require("fff.download").download_or_build_binary()
  end,
  specs = {
    {
      "AstroNvim/astrocore",
      opts = function(_, opts)
        local maps = opts.mappings
        maps.n["<Leader>fd"] = {
          function()
            require("fff").find_files()
          end,
          desc = "Find files (fff)",
        }
        maps.n["<Leader>fz"] = {
          function()
            require("fff").live_grep { grep = { modes = { "fuzzy", "plain" } } }
          end,
          desc = "Live grep fuzzy/plain (fff)",
        }
      end,
    },
  },
  opts = {
    debug = {
      enabled = false,
      show_scores = false,
    },
  },
}
