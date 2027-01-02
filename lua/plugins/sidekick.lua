---@type LazySpec
return {
  "folke/sidekick.nvim",
  cmd = "Sidekick",
  config = function(_, opts)
    require("sidekick").setup(opts)
    require("sidekick.cli.context").ctx = require("sidekick_context").get
  end,
  keys = {
    {
      "<Leader>aa",
      function()
        require("sidekick.cli").toggle()
      end,
      desc = "Toggle AI CLI",
    },
    {
      "<Leader>ac",
      function()
        require("sidekick.cli").toggle { name = "codex" }
      end,
      desc = "Toggle Codex",
    },
    {
      "<Leader>as",
      function()
        require("sidekick.cli").select { filter = { installed = true } }
      end,
      desc = "Select AI CLI",
    },
    {
      "<Leader>at",
      function()
        require("sidekick.cli").send { msg = "{this}" }
      end,
      mode = { "n", "x" },
      desc = "Send context to AI",
    },
    {
      "<Leader>av",
      function()
        require("sidekick.cli").send { msg = "{selection}" }
      end,
      mode = "x",
      desc = "Send selection to AI",
    },
    {
      "<Leader>ap",
      function()
        require("sidekick.cli").prompt()
      end,
      desc = "Select AI prompt",
    },
  },
  opts = {
    nes = { enabled = false },
    cli = {
      tools = {
        codex = {
          cmd = { vim.fn.exepath "codex" ~= "" and vim.fn.exepath "codex" or vim.fn.expand "~/.local/bin/codex" },
        },
      },
    },
  },
}
