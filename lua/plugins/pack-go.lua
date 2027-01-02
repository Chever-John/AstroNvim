--TODO: https://github.com/golang/go/issues/60903
local set_mappings = require("astrocore").set_mappings

local leetcode_root = vim.fs.normalize(vim.fn.stdpath "data" .. "/leetcode")

local function params_root_dir(params)
  if not params then
    return nil
  end
  if params.rootPath and params.rootPath ~= "" then
    return params.rootPath
  end
  if params.rootUri and params.rootUri ~= "" then
    return vim.uri_to_fname(params.rootUri)
  end
  local ws = params.workspaceFolders
  if ws and ws[1] and ws[1].uri then
    return vim.uri_to_fname(ws[1].uri)
  end
  return nil
end

local function set_leetcode_gopls(params, config)
  local root_dir = params_root_dir(params)
  if not root_dir or vim.fs.normalize(root_dir) ~= leetcode_root then
    return
  end

  config.settings = vim.tbl_deep_extend("force", config.settings or {}, {
    gopls = { analyses = { unusedfunc = false } },
  })
end

local function preview_stack_trace()
  local current_line = vim.api.nvim_get_current_line()
  local patterns_list = {
    "([^%s]+/[^%s]+%.go):(%d+)", -- 匹配文件路径和行号
  }

  local function try_patterns(patterns, line)
    for _, pattern in ipairs(patterns) do
      local filepath, line_nr = string.match(line, pattern)
      if filepath and line_nr then
        return filepath, tonumber(line_nr), 0
      end
    end
    return nil, nil, nil
  end

  local filepath, line_nr, column_nr = try_patterns(patterns_list, current_line)
  if filepath then
    vim.cmd ":wincmd k"
    vim.cmd.edit(vim.fn.fnameescape(filepath))
    vim.api.nvim_win_set_cursor(0, { line_nr, column_nr })
  end
end

-- NOTE: gopls commands
-- GoTagAdd add tags
-- GOTagRm remove tags
-- GoCmt add cmt
-- GoFillStruct	auto fill struct
-- GoFillSwitch	fill switch
-- GoIfErr	Add if err
-- GoFixPlurals	change func foo(b int, a int, r int) -> func foo(b, a, r int)

---@type LazySpec
return {
  {
    "AstroNvim/astrocore",
    ---@type AstroCoreOpts
    opts = {
      filetypes = { extension = { api = "goctl" } },
      treesitter = {
        ensure_installed = { "go", "gomod", "gosum", "gowork" },
      },
      autocmds = {
        go_indent = {
          {
            event = "FileType",
            pattern = "go",
            desc = "Use 4-column hard tabs for Go buffers",
            callback = function(args)
              vim.bo[args.buf].tabstop = 4
              vim.bo[args.buf].shiftwidth = 4
              vim.bo[args.buf].softtabstop = 4
              vim.bo[args.buf].expandtab = false
            end,
          },
        },
        pack_go_brackets = {
          {
            event = "FileType",
            pattern = "go",
            desc = "Auto-pair Go brackets/braces on enter",
            callback = function(args)
              vim.keymap.set("i", "[<CR>", "[<CR>]<ESC>O", { buffer = args.buf, silent = true })
              vim.keymap.set("i", "{<CR>", "{<CR>}<ESC>O", { buffer = args.buf, silent = true })
            end,
          },
        },
      },
    },
  },
  {
    "NMAC427/guess-indent.nvim",
    optional = true,
    opts = function(_, opts)
      opts.filetype_exclude =
        require("astrocore").list_insert_unique(opts.filetype_exclude or { "netrw", "tutor" }, { "go" })
    end,
  },
  {
    "AstroNvim/astrolsp",
    optional = true,
    ---@type AstroLSPOpts
    opts = {
      ---@diagnostic disable: missing-fields
      config = {
        gopls = {
          before_init = set_leetcode_gopls,
          on_attach = function(client, _)
            -- 下面这行代码创建了一个自动命令，该自动命令会在终端打开、终端关闭或进入缓冲区时触发。
            local dap_repl_group = vim.api.nvim_create_augroup("pack_go_dap_repl", { clear = true })
            vim.api.nvim_create_autocmd({ "TermOpen", "TermClose", "BufEnter" }, {
              group = dap_repl_group,
              -- pattern 匹配所有文件
              pattern = "*",
              desc = "Jump to error line from pack-go",
              -- callback 自动命令的回调函数
              callback = function()
                -- 获取当前缓冲区的名字
                local buf_name = vim.api.nvim_buf_get_name(0)
                if vim.bo.filetype == "dap-repl" and buf_name:match "%[dap%-repl%-%d+%]" then
                  set_mappings({
                    n = {
                      ["gd"] = {
                        preview_stack_trace,
                        desc = "Jump to error line",
                      },
                    },
                  }, { buffer = true })
                end
              end,
            })

            set_mappings({
              n = {
                ["<Leader>fi"] = {
                  [[<cmd>lua require'telescope'.extensions.goimpl.goimpl{}<CR>]],
                  desc = "Find Go interface implementation",
                },
              },
            }, { buffer = true })

            if not client.server_capabilities.semanticTokensProvider then
              local semantic = client.config.capabilities.textDocument.semanticTokens
              client.server_capabilities.semanticTokensProvider = {
                full = true,
                legend = {
                  tokenTypes = semantic.tokenTypes,
                  tokenModifiers = semantic.tokenModifiers,
                },
                range = true,
              }
            end
          end,
          settings = {
            gopls = {
              analyses = {
                ST1003 = false,
                SA5008 = false,
                fieldalignment = false,
                fillreturns = true,
                nilness = true,
                nonewvars = true,
                shadow = true,
                undeclaredname = true,
                unreachable = true,
                unusedparams = true,
                unusedwrite = true,
                useany = true,
              },
              codelenses = {
                gc_details = false, -- Show a code lens toggling the display of gc's choices.
                generate = true, -- show the `go generate` lens.
                regenerate_cgo = true,
                test = true,
                tidy = true,
                upgrade_dependency = true,
                vendor = true,
              },
              hints = {
                assignVariableTypes = true,
                compositeLiteralFields = true,
                compositeLiteralTypes = true,
                constantValues = true,
                functionTypeParameters = true,
                parameterNames = true,
                rangeVariableTypes = true,
              },
              completeUnimported = true,
              diagnosticsDelay = "500ms",
              gofumpt = true,
              matcher = "Fuzzy",
              semanticTokens = true,
              staticcheck = true,
              symbolMatcher = "fuzzy",
              usePlaceholders = false,
            },
          },
        },
      },
    },
  },
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    optional = true,
    opts = function(_, opts)
      opts.ensure_installed = require("astrocore").list_insert_unique(
        opts.ensure_installed,
        { "delve", "gopls", "gomodifytags", "gotests", "iferr", "impl", "goimports" }
      )
    end,
  },
  {
    "mfussenegger/nvim-dap",
    optional = true,
    dependencies = {
      {
        "leoluz/nvim-dap-go",
        opts = {},
      },
    },
  },
  {
    "edolphin-ydf/goimpl.nvim",
    ft = "go",
    dependencies = {
      { "nvim-lua/plenary.nvim" },
      { "nvim-lua/popup.nvim" },
      { "nvim-telescope/telescope.nvim" },
      { "nvim-treesitter/nvim-treesitter" },
    },
    config = function()
      require("telescope").load_extension "goimpl"
    end,
  },
  {
    "olexsmir/gopher.nvim",
    ft = "go",
    build = function()
      if not require("lazy.core.config").spec.plugins["mason.nvim"] then
        vim.print "Installing go dependencies..."
        vim.cmd.GoInstallDeps()
      end
    end,
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-treesitter/nvim-treesitter",
      { "mason-org/mason.nvim", optional = true }, -- by default use Mason for go dependencies
    },
    opts = {},
  },
  {
    "nvim-neotest/neotest",
    optional = true,
    dependencies = { "nvim-neotest/neotest-go" },
    opts = function(_, opts)
      if not opts.adapters then
        opts.adapters = {}
      end
      table.insert(opts.adapters, require "neotest-go"(require("astrocore").plugin_opts "neotest-go"))
    end,
  },
  {
    "chaozwn/goctl.nvim",
    ft = "goctl",
    enabled = vim.fn.executable "goctl" == 1,
    opts = function()
      local group = vim.api.nvim_create_augroup("GoctlAutocmd", { clear = true })
      vim.api.nvim_create_autocmd("FileType", {
        group = group,
        pattern = "goctl",
        callback = function()
          -- set up format keymap
          vim.keymap.set(
            "n",
            "<Leader>lf",
            "<Cmd>GoctlApiFormat<CR>",
            { silent = true, noremap = true, buffer = true, desc = "Format Buffer" }
          )
        end,
      })
    end,
  },
  {
    "stevearc/conform.nvim",
    optional = true,
    opts = {
      formatters_by_ft = {
        go = { "goimports", lsp_format = "last" },
      },
    },
  },
  {
    "maxandron/goplements.nvim",
    ft = "go",
    cmd = { "GoplementsEnable", "GoplementsDisable", "GoplementsToggle" },
    specs = {
      {
        "AstroNvim/astrocore",
        opts = function(_, opts)
          opts.mappings.n["<Leader>le"] = { "<Cmd>GoplementsToggle<CR>", desc = "Toggle Go interface annotations" }
        end,
      },
    },
    opts = {},
  },
  {
    "fredrikaverpil/godoc.nvim",
    version = "*",
    cmd = "GoDoc",
    lazy = true,
    specs = {
      {
        "AstroNvim/astrocore",
        opts = function(_, opts)
          opts.mappings.n["<Leader>fD"] = { "<Cmd>GoDoc<CR>", desc = "GoDoc search" }
        end,
      },
    },
    opts = {
      picker = { type = "snacks" },
    },
  },
  {
    "echasnovski/mini.icons",
    optional = true,
    opts = {
      file = {
        [".go-version"] = { glyph = "", hl = "MiniIconsBlue" },
      },
      filetype = {
        gotmpl = { glyph = "󰟓", hl = "MiniIconsGrey" },
      },
    },
  },
}
