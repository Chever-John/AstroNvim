local utils = require "astrocore"
local is_available = require("astrocore").is_available
local set_mappings = require("astrocore").set_mappings
-- print(vim.fn.stdpath "data" .. "/lazy/rust-prettifier-for-lldb/rust_prettifier_for_lldb.py")
---@type LazySpec
return {
  {
    "AstroNvim/astrolsp",
    ---@type AstroLSPOpts
    opts = {
      ---@diagnostic disable: missing-fields
      config = {
        basedpyright = {
          on_attach = function()
            local maps = utils.empty_map_table()
            if is_available "venv-selector.nvim" then
              maps.n["<Leader>lv"] = {
                "<cmd>VenvSelect<CR>",
                desc = "Select VirtualEnv",
              }
              maps.n["<Leader>lV"] = {
                function()
                  local vs_ok, vs = pcall(require, "venv-selector")
                  local active_venv
                  if vs_ok then
                    if type(vs.venv) == "function" then
                      active_venv = vs.venv()
                    elseif type(vs.get_active_venv) == "function" then
                      active_venv = vs.get_active_venv()
                    end
                  end
                  local label = (type(active_venv) == "string" and active_venv ~= "") and active_venv or "none"
                  vim.api.nvim_echo({ { "Current Env: " .. label, "Normal" } }, true, {})
                end,
                desc = "Show Current VirtualEnv",
              }
            end
            maps.n["<Leader>lo"] = {
              "<cmd>PyrightOrganizeImports<CR>",
              desc = "Organize Imports",
            }
            set_mappings(maps, { buffer = true })
          end,
          before_init = function(_, c)
            if not c.settings then
              c.settings = {}
            end
            if not c.settings.python then
              c.settings.python = {}
            end
            if not c.settings.python.pythonPath or c.settings.python.pythonPath == "" then
              local python = vim.fn.exepath "python"
              if python == "" then
                python = vim.fn.exepath "python3"
              end
              if python ~= "" then
                c.settings.python.pythonPath = python
              end
            end
          end,
          filetypes = { "python" },
          single_file_support = true,
          root_dir = function(fname)
            if not fname or fname == "" then
              return nil
            end
            return vim.fs.root(fname, ".git")
              or vim.fs.root(fname, {
                "pyproject.toml",
                "setup.py",
                "setup.cfg",
                "requirements.txt",
                "Pipfile",
                "pyrightconfig.json",
              })
          end,
          settings = {
            basedpyright = {
              analysis = {
                typeCheckingMode = "basic",
                autoImportCompletions = true,
                autoSearchPaths = true,
                diagnosticMode = "openFilesOnly",
                useLibraryCodeForTypes = true,
                reportMissingTypeStubs = false,
                diagnosticSeverityOverrides = {
                  reportUnusedImport = "information",
                  reportUnusedFunction = "information",
                  reportUnusedVariable = "information",
                  reportGeneralTypeIssues = "none",
                  reportOptionalMemberAccess = "none",
                  reportOptionalSubscript = "none",
                  reportPrivateImportUsage = "none",
                },
              },
            },
          },
        },
      },
    },
  },
  {
    "nvim-treesitter/nvim-treesitter",
    optional = true,
    opts = function(_, opts)
      if opts.ensure_installed ~= "all" then
        opts.ensure_installed = utils.list_insert_unique(opts.ensure_installed, { "python", "toml", "ninja", "rst" })
      end
    end,
  },
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    optional = true,
    opts = function(_, opts)
      opts.ensure_installed =
        require("astrocore").list_insert_unique(opts.ensure_installed, { "basedpyright", "black", "isort", "debugpy" })
    end,
  },
  {
    "linux-cultist/venv-selector.nvim",
    ft = "python",
    branch = "regexp",
    enabled = vim.fn.executable "fd" == 1 or vim.fn.executable "fdfind" == 1 or vim.fn.executable "fd-find" == 1,
    dependencies = {
      { "nvim-telescope/telescope.nvim", branch = "0.1.x", dependencies = { "nvim-lua/plenary.nvim" } },
    },
    opts = {},
    cmd = "VenvSelect",
  },
  {
    "mfussenegger/nvim-dap-python",
    ft = "python", -- NOTE: ft: lazy-load on filetype
    config = function()
      if vim.fn.has "win32" == 1 then
        require("dap-python").setup(require("utils").get_pkg_path("debugpy", "/venv/Scripts/pythonw.exe"))
      else
        require("dap-python").setup(require("utils").get_pkg_path("debugpy", "/venv/bin/python"))
      end
    end,
  },
  {
    "nvim-neotest/neotest",
    optional = true,
    dependencies = { "nvim-neotest/neotest-python" },
    opts = function(_, opts)
      if not opts.adapters then
        opts.adapters = {}
      end
      table.insert(opts.adapters, require "neotest-python"(require("astrocore").plugin_opts "neotest-python"))
    end,
  },
  {
    "stevearc/conform.nvim",
    optional = true,
    opts = {
      formatters_by_ft = {
        python = { "isort", "black" },
      },
    },
  },
}
