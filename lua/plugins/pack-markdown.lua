local astrocore = require "astrocore"

local markdown_table_change = function()
  vim.ui.input({ prompt = "Separate Char: " }, function(input)
    if not input or #input == 0 then
      return
    end
    local execute_command = ([[:'<,'>MakeTable! ]] .. input)
    vim.cmd(execute_command)
  end)
end

-- 以函数形式定义 linter：nvim-lint 每次运行前都会调用求值，
-- --config 跟随当前 cwd 动态解析，且只在配置文件真实存在时才传入
local function markdownlint()
  local linter = vim.deepcopy(require "lint.linters.markdownlint")
  local project_config = vim.fn.getcwd() .. "/.markdownlint.jsonc"
  local system_config = vim.fn.stdpath "config" .. "/.markdownlint.jsonc"
  local config = vim.fn.filereadable(project_config) == 1 and project_config or system_config
  if vim.fn.filereadable(config) == 1 then
    vim.list_extend(linter.args, { "--config", config })
  end
  return linter
end

-- 动态探测可用的 LaTeX 转换器；均不可用时关闭渲染以避免 health 报错
local function latex_config()
  local local_latexencode = vim.fn.expand "~/.local/bin/latexencode"
  local candidates = {
    vim.fn.exepath "latex2text",
    vim.fn.exepath "latexencode",
    vim.fn.executable(local_latexencode) == 1 and local_latexencode or "",
  }
  for _, candidate in ipairs(candidates) do
    if candidate ~= "" then
      return { enabled = true, converter = candidate }
    end
  end
  return { enabled = false, converter = "latex2text" }
end

---@type LazySpec
return {
  {
    "AstroNvim/astrocore",
    ---@param opts AstroCoreOpts
    opts = function(_, opts)
      return require("astrocore").extend_tbl(opts, {
        options = {
          g = {
            mkdp_auto_close = 0,
            mkdp_combine_preview = 1,
          },
        },
      })
    end,
  },
  {
    "AstroNvim/astrolsp",
    ---@type AstroLSPOpts
    opts = {
      ---@diagnostic disable: missing-fields
      config = {
        marksman = {
          on_attach = function()
            local maps = astrocore.empty_map_table()
            if astrocore.is_available "markdown-preview.nvim" then
              maps.n["<Leader>lz"] = { "<cmd>MarkdownPreview<CR>", desc = "Markdown Start Preview" }
              maps.n["<Leader>lZ"] = { "<cmd>MarkdownPreviewStop<CR>", desc = "Markdown Stop Preview" }
            end
            if astrocore.is_available "pastify.nvim" then
              maps.n["<Leader>lp"] = { "<cmd>PastifyAfter<CR>", desc = "Markdown Paste Image After" }
              maps.n["<Leader>lP"] = { "<cmd>Pastify<CR>", desc = "Markdown Paste Image" }
            end
            if astrocore.is_available "vim-maketable" then
              maps.x["<Leader>lt"] = { [[:'<,'>MakeTable! \t<CR>]], desc = "Markdown csv to table(Default:\\t)" }
              maps.x["<Leader>lT"] = { markdown_table_change, desc = "Markdown csv to table with separate char" }
            end
            if next(maps.n) ~= nil or next(maps.x) ~= nil then
              astrocore.set_mappings(maps, { buffer = true })
            end
          end,
        },
      },
    },
  },
  {
    "nvim-treesitter/nvim-treesitter",
    optional = true,
    opts = function(_, opts)
      if opts.ensure_installed ~= "all" then
        opts.ensure_installed =
          astrocore.list_insert_unique(opts.ensure_installed, { "markdown", "markdown_inline", "html" })
      end
    end,
  },
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    optional = true,
    opts = function(_, opts)
      opts.ensure_installed =
        require("astrocore").list_insert_unique(opts.ensure_installed, { "marksman", "prettierd", "markdownlint" })
    end,
  },
  -- install with yarn or npm
  {
    "iamcco/markdown-preview.nvim",
    cmd = { "MarkdownPreviewToggle", "MarkdownPreview", "MarkdownPreviewStop" },
    build = "cd app && yarn install",
    ft = { "markdown", "markdown.mdx" },
    init = function()
      local plugin = require("lazy.core.config").spec.plugins["markdown-preview.nvim"]
      vim.g.mkdp_filetypes = require("lazy.core.plugin").values(plugin, "ft", true)
    end,
  },
  {
    "TobinPalmer/pastify.nvim",
    cmd = { "Pastify", "PastifyAfter" },
    opts = {
      absolute_path = false,
      apikey = "",
      local_path = "/assets/imgs/",
      save = "local",
    },
  },
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = { "markdown", "markdown.mdx" },
    opts = function(_, opts)
      opts.bullet = { right_pad = 1 }
      opts.latex = latex_config()
      return opts
    end,
    dependencies = { "nvim-treesitter/nvim-treesitter", "echasnovski/mini.nvim" },
  },
  {
    "mattn/vim-maketable",
    cmd = "MakeTable",
    ft = { "markdown", "markdown.mdx" },
  },
  {
    "stevearc/conform.nvim",
    optional = true,
    opts = {
      formatters_by_ft = {
        markdown = { "prettierd", "prettier", stop_after_first = true },
      },
    },
  },
  {
    "mfussenegger/nvim-lint",
    optional = true,
    opts = {
      linters = {
        markdownlint = markdownlint,
      },
      linters_by_ft = {
        markdown = { "markdownlint" },
      },
    },
  },
}
