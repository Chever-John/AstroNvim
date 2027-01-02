---@param question lc.ui.Question
local function inject_go_stubs(question)
  local bufnr = (question and question.bufnr) or vim.api.nvim_get_current_buf()
  if not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end
  if (question and question.lang and question.lang ~= "golang") and vim.bo[bufnr].filetype ~= "go" then
    return
  end

  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local start_idx, end_idx
  local declared_types, declared_funcs, declared_methods = {}, {}, {}

  local in_comment = false
  for i, line in ipairs(lines) do
    if line:match "^//%s*@leet%s+start" then
      start_idx = i
    elseif line:match "^//%s*@leet%s+end" then
      end_idx = i
    end

    if in_comment then
      if line:find "%*/" then
        in_comment = false
      end
    elseif line:match "^%s*/%*" then
      if not line:find "%*/" then
        in_comment = true
      end
    elseif not line:match "^%s*//" then
      local tname = line:match "^%s*type%s+([%w_]+)%s+"
      if tname then
        declared_types[tname] = true
      end
      local fname = line:match "^%s*func%s+([%w_]+)%s*%("
      if fname then
        declared_funcs[fname] = true
      end
      local recv, mname = line:match "^%s*func%s*(%b())%s*([%w_]+)%s*%("
      if recv and mname then
        local rtype = recv:match "([%w_]+)%s*%)$" or ""
        declared_methods[rtype .. "." .. mname] = true
      end
    end
  end

  if not start_idx or not end_idx or end_idx <= start_idx then
    return
  end

  local function brace_delta(s)
    local open = select(2, s:gsub("{", ""))
    local close = select(2, s:gsub("}", ""))
    return open - close
  end

  local stubs, type_lines = {}, {}
  local collecting_type, depth = nil, 0
  in_comment = false

  for i = start_idx + 1, end_idx - 1 do
    local line = lines[i]
    local comment_text = nil
    local stop_after_comment = false
    if not in_comment then
      local open_pos, open_end = line:find "^%s*/%*"
      if open_pos then
        local close_pos = line:find("%*/", open_end + 1)
        if close_pos then
          comment_text = line:sub(open_end + 1, close_pos - 1)
          local trailing = line:sub(close_pos + 2)
          stop_after_comment = trailing:match "%S" ~= nil and trailing:match "^%s*//" == nil
        else
          in_comment = true
          comment_text = line:sub(open_end + 1)
        end
      elseif line:match "%S" and not line:match "^%s*//" then
        -- 遇到正式代码即停止，避免误解析设计题底部的调用示例注释
        break
      end
    else
      local close_pos = line:find "%*/"
      if close_pos then
        in_comment = false
        comment_text = line:sub(1, close_pos - 1)
        local trailing = line:sub(close_pos + 2)
        stop_after_comment = trailing:match "%S" ~= nil and trailing:match "^%s*//" == nil
      else
        comment_text = line
      end
    end

    if comment_text then
      local stripped = comment_text:gsub("^%s*%*+%s?", "")
      local trimmed = vim.trim(stripped)
      if collecting_type then
        table.insert(type_lines, trimmed == "}" and "}" or stripped)
        depth = depth + brace_delta(trimmed)
        if depth <= 0 then
          if not declared_types[collecting_type] then
            vim.list_extend(stubs, type_lines)
            declared_types[collecting_type] = true
          end
          collecting_type, type_lines, depth = nil, {}, 0
        end
      else
        local tname = trimmed:match "^type%s+([%w_]+)%s+"
        if tname then
          local d = brace_delta(trimmed)
          if d <= 0 then
            if not declared_types[tname] then
              table.insert(stubs, trimmed)
              declared_types[tname] = true
            end
          else
            collecting_type, type_lines, depth = tname, { trimmed }, d
          end
        elseif trimmed:match "^func%s+" then
          local decl = trimmed:gsub("%s*{%s*}%s*$", ""):gsub("%s*;%s*$", "")
          local fname = decl:match "^func%s+([%w_]+)%s*%("
          if fname and not declared_funcs[fname] then
            table.insert(stubs, decl)
            declared_funcs[fname] = true
          else
            local recv, mname = decl:match "^func%s*(%b())%s*([%w_]+)%s*%("
            if recv and mname then
              local key = (recv:match "([%w_]+)%s*%)$" or "") .. "." .. mname
              if not declared_methods[key] then
                table.insert(stubs, decl)
                declared_methods[key] = true
              end
            end
          end
        end
      end
    end
    if stop_after_comment then
      break
    end
  end

  if #stubs > 0 then
    local was_modified = vim.bo[bufnr].modified
    local insert_lines = { "", "// LeetCode API stubs (local LSP only)" }
    vim.list_extend(insert_lines, stubs)
    if was_modified then
      pcall(vim.cmd.undojoin)
    end
    vim.api.nvim_buf_set_lines(bufnr, end_idx, end_idx, false, insert_lines)
    if not was_modified then
      vim.api.nvim_buf_call(bufnr, function()
        vim.cmd "silent! noautocmd write"
      end)
    end
  end
end

---@type LazySpec
return {
  "kawre/leetcode.nvim",
  cmd = "Leet",
  dependencies = {
    { "nvim-telescope/telescope.nvim" },
    { "nvim-lua/plenary.nvim" }, -- required by telescope
    { "MunifTanjim/nui.nvim" },

    -- optional
    { "rcarriga/nvim-notify", optional = true },
    { "nvim-tree/nvim-web-devicons", optional = true },
  },
  specs = {
    {
      "nvim-treesitter/nvim-treesitter",
      optional = true,
      opts = function(_, opts)
        if opts.ensure_installed ~= "all" then
          opts.ensure_installed = require("astrocore").list_insert_unique(opts.ensure_installed, { "html" })
        end
      end,
    },
    {
      "AstroNvim/astrocore",
      ---@type AstroCoreOpts
      opts = {
        autocmds = {
          leetcode_autostart = {
            {
              event = "VimEnter",
              desc = "Start leetcode.nvim on startup",
              nested = true,
              callback = function()
                if vim.fn.argc() ~= 1 then
                  return
                end -- return if more than one argument given
                local arg = vim.tbl_get(require("astrocore").plugin_opts "leetcode.nvim", "arg") or "leetcode.nvim"
                if vim.fn.argv()[1] ~= arg then
                  return
                end -- return if argument doesn't match trigger
                local lines = vim.api.nvim_buf_get_lines(0, 0, -1, true)
                if #lines > 1 or (#lines == 1 and lines[1]:len() > 0) then
                  return
                end -- return if buffer is non-empty
                require("leetcode").start(true)
              end,
            },
          },
        },
      },
    },
  },
  opts = function()
    return {
      ---@type lc.lang
      lang = "golang",

      -- leetcode.nvim 默认用 Conceal 渲染正文，oldworld 下几乎与背景同色。
      theme = {
        normal = { fg = vim.api.nvim_get_hl(0, { name = "Normal" }).fg },
      },

      cn = {
        enabled = true,
        translator = true,
        translate_problems = true,
      },

      ---@type table<lc.lang, lc.inject>
      injector = {
        ["python3"] = {
          before = true,
        },
        ["golang"] = {
          -- //go:build ignore 让 gopls 把每道题当独立单文件处理
          -- （gopls 默认 standaloneTags 含 ignore），避免多道题
          -- 同属 package main 时互报 redeclared。
          -- build tag 与 package 之间必须留空行。
          before = { "//go:build ignore", "", "package main" },
          after = {
            "type TreeNode struct {",
            "\tVal   int",
            "\tLeft  *TreeNode",
            "\tRight *TreeNode",
            "}",
            "",
            "type ListNode struct {",
            "\tVal  int",
            "\tNext *ListNode",
            "}",
            "",
            "// Hello, Chever",
          },
        },
      },

      hooks = {
        ["question_enter"] = {
          inject_go_stubs,
        },
      },
    }
  end,
}
