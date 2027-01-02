---@type LazySpec
return {
  "saghen/blink.cmp",
  opts = function(_, opts)
    return require("astrocore").extend_tbl(opts, {
      snippets = { preset = "luasnip" },
      keymap = {
        ["<C-K>"] = { "select_prev", "fallback" },
        ["<C-P>"] = { "select_prev", "show", "fallback" },
        ["<Up>"] = { "select_prev", "fallback" },
        ["<C-J>"] = { "select_next", "fallback" },
        ["<C-N>"] = { "select_next", "show", "fallback" },
        ["<Down>"] = { "select_next", "fallback" },
        ["<C-B>"] = { "scroll_documentation_up", "fallback" },
        ["<C-F>"] = { "scroll_documentation_down", "fallback" },
        ["<C-Space>"] = { "show", "show_documentation", "hide_documentation" },
        ["<C-e>"] = { "hide", "fallback" },
        ["<CR>"] = { "accept", "fallback" },
        ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
        ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
      },
      completion = {
        list = {
          selection = { preselect = false, auto_insert = true },
        },
        menu = {
          border = "rounded",
        },
        documentation = {
          window = {
            border = "rounded",
          },
        },
        ghost_text = {
          enabled = true,
        },
      },
      cmdline = {
        enabled = true,
        keymap = {
          preset = "none",
          ["<C-K>"] = { "select_prev", "fallback" },
          ["<C-P>"] = { "select_prev", "show", "fallback" },
          ["<Up>"] = { "select_prev", "fallback" },
          ["<C-J>"] = { "select_next", "fallback" },
          ["<C-N>"] = { "select_next", "show", "fallback" },
          ["<Down>"] = { "select_next", "fallback" },
          ["<C-Space>"] = { "show", "fallback" },
          ["<C-e>"] = { "hide", "fallback" },
          ["<Tab>"] = { "show_and_insert", "select_next", "fallback" },
          ["<S-Tab>"] = { "show_and_insert", "select_prev", "fallback" },
          ["<CR>"] = { "accept_and_enter", "fallback" },
        },
        sources = function()
          local cmd_type = vim.fn.getcmdtype()
          if cmd_type == "/" or cmd_type == "?" then
            return { "buffer" }
          end
          if cmd_type == ":" or cmd_type == "@" then
            return { "cmdline", "path" }
          end
          return {}
        end,
        completion = {
          list = {
            selection = { preselect = false, auto_insert = true },
          },
          menu = {
            auto_show = true,
          },
          ghost_text = {
            enabled = false,
          },
        },
      },
    })
  end,
}
