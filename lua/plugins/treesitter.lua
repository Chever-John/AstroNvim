-- Neovim 0.12 移除了 query predicate/directive 注册时 `all = false` 的兼容层，
-- 且即使 `all = false`，`iter_matches` 也会为每个捕获返回 TSNode 列表；
-- 而已归档的 nvim-treesitter master 仍期待单个 TSNode。
-- 下面在按需加载时补齐 TSNode 列表兼容，迁移到 nvim-treesitter main 分支后应删除本 shim。
local tsnode_mt

local function probe_tsnode(u)
  return u:type()
end

local function is_node_userdata(value)
  if type(value) ~= "userdata" then
    return false
  end
  local mt = getmetatable(value)
  if mt and mt == tsnode_mt then
    return true
  end
  local ok, node_type = pcall(probe_tsnode, value)
  if ok and type(node_type) == "string" then
    if mt and not tsnode_mt then
      tsnode_mt = mt
    end
    return true
  end
  return false
end

local function patch_treesitter_query_results()
  local queries = require "nvim-treesitter.query"
  if queries.__nvim012_node_result_compat then
    return
  end

  local function to_node(entry)
    if type(entry) == "table" then
      return entry[#entry]
    end
    return entry
  end

  local function is_node_list(value)
    local len = #value
    if len == 0 then
      return false
    end
    for key, item in pairs(value) do
      if type(key) ~= "number" or key < 1 or key > len or math.floor(key) ~= key then
        return false
      end
      if not is_node_userdata(item) then
        return false
      end
    end
    return true
  end

  local tsrange = require "nvim-treesitter.tsrange"
  local original_from_nodes = tsrange.TSRange and tsrange.TSRange.from_nodes
  if type(original_from_nodes) == "function" and not tsrange.TSRange.__from_nodes_compat then
    tsrange.TSRange.from_nodes = function(buf, start_node, end_node)
      return original_from_nodes(buf, to_node(start_node), to_node(end_node))
    end
    tsrange.TSRange.__from_nodes_compat = true
  end

  local original = queries.iter_prepared_matches
  if type(original) ~= "function" then
    return
  end

  local function normalize(value, seen)
    if type(value) ~= "table" then
      return value
    end
    -- Fast path: unwrap strict single-element { TSNode } lists without allocating or tracking in `seen`.
    local k1, v1 = next(value)
    if k1 == 1 and next(value, k1) == nil and is_node_userdata(v1) then
      return v1
    end
    if not seen then
      seen = {}
    elseif seen[value] then
      return value
    end
    seen[value] = true

    if is_node_list(value) then
      return value[#value]
    end

    for key, child in pairs(value) do
      if type(child) == "table" then
        local normalized = normalize(child, seen)
        if normalized ~= child then
          value[key] = normalized
        end
      end
    end
    return value
  end

  queries.iter_prepared_matches = function(...)
    local iterator = original(...)
    return function()
      local match = iterator()
      if type(match) ~= "table" then
        return match
      end
      return normalize(match)
    end
  end
  queries.__nvim012_node_result_compat = true
end

local function patch_treesitter_query_handlers()
  local query = vim.treesitter.query

  ---@param entry TSNode|TSNode[]|nil
  ---@return TSNode|nil
  local function to_node(entry)
    if type(entry) == "table" then
      return entry[#entry]
    end
    return entry
  end

  local html_script_type_languages = {
    ["importmap"] = "json",
    ["module"] = "javascript",
    ["application/ecmascript"] = "javascript",
    ["text/ecmascript"] = "javascript",
  }

  local injection_aliases = {
    ex = "elixir",
    pl = "perl",
    sh = "bash",
    uxn = "uxntal",
    ts = "typescript",
  }

  local opts = { force = true }

  query.add_predicate("nth?", function(match, _, _, pred)
    local node = to_node(match[pred[2]])
    local n = tonumber(pred[3])
    if node and n and node:parent() and node:parent():named_child_count() > n then
      return node:parent():named_child(n) == node
    end
    return false
  end, opts)

  query.add_predicate("is?", function(match, _, bufnr, pred)
    local locals = require "nvim-treesitter.locals"
    local node = to_node(match[pred[2]])
    if not node then
      return true
    end
    local _, _, kind = locals.find_definition(node, bufnr)
    return vim.tbl_contains({ unpack(pred, 3) }, kind)
  end, opts)

  query.add_predicate("kind-eq?", function(match, _, _, pred)
    local node = to_node(match[pred[2]])
    if not node then
      return true
    end
    return vim.tbl_contains({ unpack(pred, 3) }, node:type())
  end, opts)

  query.add_directive("set-lang-from-mimetype!", function(match, _, bufnr, pred, metadata)
    local node = to_node(match[pred[2]])
    if not node then
      return
    end
    local type_attr_value = vim.treesitter.get_node_text(node, bufnr)
    local configured = html_script_type_languages[type_attr_value]
    if configured then
      metadata["injection.language"] = configured
    else
      local parts = vim.split(type_attr_value, "/", {})
      metadata["injection.language"] = parts[#parts]
    end
  end, opts)

  query.add_directive("set-lang-from-info-string!", function(match, _, bufnr, pred, metadata)
    local node = to_node(match[pred[2]])
    if not node then
      return
    end
    local alias = vim.treesitter.get_node_text(node, bufnr):lower()
    metadata["injection.language"] = vim.filetype.match { filename = "a." .. alias }
      or injection_aliases[alias]
      or alias
  end, opts)

  query.add_directive("downcase!", function(match, _, bufnr, pred, metadata)
    local id = pred[2]
    local node = to_node(match[id])
    if not node then
      return
    end
    local text = vim.treesitter.get_node_text(node, bufnr, { metadata = metadata[id] }) or ""
    if not metadata[id] then
      metadata[id] = {}
    end
    metadata[id].text = string.lower(text)
  end, opts)
end

local function apply_nvim_012_compat(plugin)
  if plugin then
    require("lazy.core.loader").add_to_rtp(plugin)
  end
  if vim.fn.has "nvim-0.12" == 1 then
    -- AstroNvim 在启动 init 阶段就会 require query_predicates（原版注册），
    -- 这里主动先 require 让原版注册完成，随后立即用 force 覆盖。
    -- 之后任何 require 都命中缓存，不会再把原版 handler 覆盖回来。
    pcall(patch_treesitter_query_results)
    pcall(require, "nvim-treesitter.query_predicates")
    pcall(patch_treesitter_query_handlers)
  else
    pcall(require, "nvim-treesitter.query_predicates")
  end
end

local function set_prefer_git()
  -- 部分解析器（如 jsonc，托管在 gitlab）的 tarball 下载地址会 404，
  -- 导致 "Error during tarball extraction"；统一改用 git 拉取更稳。
  local ok, install = pcall(require, "nvim-treesitter.install")
  if ok then
    install.prefer_git = true
  end
end

---@type LazySpec
return {
  "nvim-treesitter/nvim-treesitter",
  init = function(plugin)
    -- 空启动（无文件参数）仅注册 rtp，避免启动期提前加载 nvim-treesitter.* 重模块。
    require("lazy.core.loader").add_to_rtp(plugin)
    if vim.fn.argc(-1) > 0 then
      apply_nvim_012_compat(plugin)
      set_prefer_git()
    end
  end,
  config = function(plugin, opts)
    apply_nvim_012_compat(plugin)
    set_prefer_git()
    require "astronvim.plugins.configs.nvim-treesitter"(plugin, opts)
  end,
  opts = {
    ensure_installed = {
      "lua",
      "vim",
      "cpp",
      "go",
      "python",
      -- add more arguments for adding more treesitter parsers
    },
    auto_install = true,
    highlight = { enable = true },
    indent = { enable = true },
    ignore_install = { "latex" },
  },
}
