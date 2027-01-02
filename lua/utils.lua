local M = {}
local uv = vim.uv

local function get_parent_dir(path)
  return path:match "(.+)/"
end

local function escape_pattern(text)
  return text:gsub("([^%w])", "%%%1")
end

local function remove_keymap(mode, key)
  for _, map in pairs(vim.api.nvim_get_keymap(mode)) do
    ---@diagnostic disable-next-line: undefined-field
    if map.lhs == key then
      vim.api.nvim_del_keymap(mode, key)
    end
  end
end

function M.write_to_file(file_name, content)
  local file = io.open(file_name, "w")
  if file then
    file:write(content)
    file:close()
  end
end

--- Gets a path to a package in the Mason registry.
--- Prefer this to `get_package`, since the package might not always be
--- available yet and trigger errors.
---@param pkg string
---@param path? string
---@param opts? { warn?: boolean }
function M.get_pkg_path(pkg, path, opts)
  pcall(require, "mason") -- make sure Mason is loaded. Will fail when generating docs
  local root = vim.env.MASON or (vim.fn.stdpath "data" .. "/mason")
  opts = opts or {}
  opts.warn = opts.warn == nil and true or opts.warn
  path = path or ""
  local ret = root .. "/packages/" .. pkg .. "/" .. path
  if opts.warn and not uv.fs_stat(ret) and not require("lazy.core.config").headless() then
    vim.schedule(function()
      vim.notify(
        ("Mason package path not found for **%s**:\n- `%s`\nYou may need to force update the package."):format(
          pkg,
          path
        ),
        vim.log.levels.WARN
      )
    end)
  end
  return ret
end

function M.file_exists(filepath)
  return vim.fn.glob(filepath) ~= ""
end

function M.insert_to_file_first_line(path, content)
  local stat, fd, err_msg, original_content
  fd, _, err_msg = uv.fs_open(path, "r", 438)
  if not fd then
    print("Error opening file: " .. (err_msg or "unknown error"))
    return
  end

  stat, _, err_msg = uv.fs_fstat(fd)
  if not stat then
    print("Error getting file stats: " .. (err_msg or "unknown error"))
    uv.fs_close(fd)
    return
  end

  original_content, _, err_msg = uv.fs_read(fd, stat.size, 0)
  if not original_content then
    print("Error reading file: " .. (err_msg or "unknown error"))
    uv.fs_close(fd)
    return
  end

  uv.fs_close(fd)

  fd, _, err_msg = uv.fs_open(path, "w", 438)
  if not fd then
    print("Error opening file for writing: " .. (err_msg or "unknown error"))
    return
  end

  _, _, err_msg = uv.fs_write(fd, content, -1)
  if err_msg then
    print("Error writing to file: " .. err_msg)
    uv.fs_close(fd)
    return
  end

  _, _, err_msg = uv.fs_write(fd, original_content, -1)
  if err_msg then
    print("Error writing original content to file: " .. err_msg)
    uv.fs_close(fd)
    return
  end

  uv.fs_close(fd)
end

-- Function to get the parent directory of a given file path
-- @param filepath: The full path of the file
-- @return: The parent directory of the file
function M.get_parent_directory(filepath)
  -- Use vim.fn.fnamemodify to modify the file path
  -- ":h" means to get the head (directory path) of the file
  return vim.fn.fnamemodify(filepath, ":h")
end

-- Function to get the immediate parent directory name of a given file path
-- @param filepath: The full path of the file
-- @return: The name of the parent directory or an empty string if no parent directory exists
function M.get_immediate_parent_directory(filepath)
  -- Use vim.fn.fnamemodify to get the head (directory path) of the file
  local parent_path = vim.fn.fnamemodify(filepath, ":h")
  -- Split the parent path by the directory separator and get the last part
  local parts = vim.split(parent_path, "/")
  -- Return the last part if it exists, otherwise return an empty string
  return parts[#parts] or nil
end

-- Function to check if a given path is a file or directory
-- @param path: The path to check
-- @return: "file" if it's a file, "directory" if it's a directory, or nil if it doesn't exist
function M.get_path_type(path)
  local stat = uv.fs_stat(path)
  if stat then
    return stat.type
  else
    return nil
  end
end

-- Function to get the extension of a file
-- e.g ./lua/init.lua => lua
-- @param filename: The full name of the file (including its extension)
-- @return: The extension of the file
function M.get_extension(filename)
  return vim.fn.fnamemodify(filename, ":e")
end

-- Function to get the filename without extension from a given path
-- @param filepath: The full path of the file
-- @return: The filename without the path and extension
function M.get_filename_without_extension(filepath)
  -- Use vim.fn.fnamemodify to modify the file path
  -- ":t:r" means to get the tail (filename) and remove the extension
  return vim.fn.fnamemodify(filepath, ":t:r")
end

function M.select_ui(vals, prompt, callback)
  local options = vim.tbl_filter(function(val)
    return vals[val] ~= ""
  end, vim.tbl_keys(vals))
  if vim.tbl_isempty(options) then
    vim.schedule(function()
      vim.notify("No values to select", vim.log.levels.WARN)
    end)
    return
  end

  table.sort(options)

  vim.ui.select(options, {
    prompt = prompt,
    format_item = function(item)
      return ("%s: %s"):format(item, vals[item])
    end,
  }, function(choice)
    local result = vals[choice]
    if result then
      if callback then
        callback(result)
      end
    else
      vim.schedule(function()
        vim.notify("No item selected", vim.log.levels.WARN)
      end)
    end
  end)
end

-- Checks if a table is empty.
-- @param t The table to check.
-- @return true if the table is nil or empty, false otherwise.
function M.is_table_empty(t)
  if t == nil or next(t) == nil then
    return true
  else
    return false
  end
end

function M.copy_file(source_file, target_file)
  local parent = get_parent_dir(target_file)
  if parent and vim.fn.isdirectory(parent) == 0 then
    local mkdir_ok = pcall(vim.fn.mkdir, parent, "p")
    if not mkdir_ok then
      vim.schedule(function()
        vim.notify("Failed to create directory: " .. parent, vim.log.levels.ERROR)
      end)
      return false
    end
  end
  local ok, err = uv.fs_copyfile(source_file, target_file)
  if not ok then
    vim.schedule(function()
      vim.notify(
        ("Failed to copy %s to %s: %s"):format(source_file, target_file, err or "unknown error"),
        vim.log.levels.ERROR
      )
    end)
    return false
  end
  vim.schedule(function()
    vim.notify("File " .. target_file .. " created success.", vim.log.levels.INFO)
  end)
  return true
end

local function get_launch_json_by_source_file(source_file)
  local target_file = vim.fn.getcwd() .. "/.vscode/launch.json"
  local file_exist = M.file_exists(target_file)
  if file_exist then
    local confirm = vim.fn.confirm("File `.vscode/launch.json` Exist, Overwrite it?", "&Yes\n&No", 1, "Question")
    if confirm == 1 then
      M.copy_file(source_file, target_file)
    end
  else
    M.copy_file(source_file, target_file)
  end
end

local function get_tasks_json_by_source_file(source_file)
  local target_file = vim.fn.getcwd() .. "/.vscode/tasks.json"
  local file_exist = M.file_exists(target_file)
  if file_exist then
    local confirm = vim.fn.confirm("File `.vscode/tasks.json` Exist, Overwrite it?", "&Yes\n&No", 1, "Question")
    if confirm == 1 then
      M.copy_file(source_file, target_file)
    end
  else
    M.copy_file(source_file, target_file)
  end
end

function M.create_launch_json()
  vim.ui.select({
    "go",
    "node",
    "rust",
    "python",
  }, { prompt = "Select Language Debug Template", default = "go" }, function(select)
    if not select then
      return
    end
    if select == "go" then
      local source_file = vim.fn.stdpath "config" .. "/.vscode/go_launch.json"
      get_launch_json_by_source_file(source_file)
    elseif select == "node" then
      local source_file = vim.fn.stdpath "config" .. "/.vscode/node_launch.json"
      get_launch_json_by_source_file(source_file)
    elseif select == "rust" then
      local source_file = vim.fn.stdpath "config" .. "/.vscode/rust_launch.json"
      get_launch_json_by_source_file(source_file)
      source_file = vim.fn.stdpath "config" .. "/.vscode/rust_tasks.json"
      get_tasks_json_by_source_file(source_file)
    elseif select == "python" then
      local source_file = vim.fn.stdpath "config" .. "/.vscode/python_launch.json"
      get_launch_json_by_source_file(source_file)
    end
  end)
end

function M.remove_lsp_cwd(path, client_name)
  local cwd = M.get_lsp_root_dir(client_name)

  if cwd == nil then
    return nil
  end
  cwd = escape_pattern(cwd)

  return path:gsub("^" .. cwd, "")
end

function M.get_lsp_root_dir(client_name)
  local clients = vim.lsp.get_clients()

  if next(clients) == nil then
    return nil
  end

  for _, client in ipairs(clients) do
    if client.name == client_name then
      local root_dir = client.config.root_dir
      if root_dir then
        return root_dir
      end
    end
  end

  return nil
end

-- This file is automatically ran last in the setup process and is a good place to configure
-- augroups/autocommands and custom filetypes also this just pure lua so
-- anything that doesn't fit in the normal config locations above can go here
function M.yaml_ft(path, bufnr)
  local buf_text = table.concat(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false), "\n")
  if
    -- check if file is in roles, tasks, or handlers folder
    vim.regex("(tasks\\|roles\\|handlers)/"):match_str(path)
    -- check for known ansible playbook text and if found, return yaml.ansible
    or vim.regex("hosts:\\|tasks:"):match_str(buf_text)
  then
    return "yaml.ansible"
  elseif vim.regex("AWSTemplateFormatVersion:"):match_str(buf_text) then
    return "yaml.cfn"
  else -- return yaml if nothing else
    return "yaml"
  end
end

-- better_search 函数，用于改进 Neovim 的搜索功能，并处理潜在的错误。
-- 它返回了一个函数，这个返回的函数才是实际执行搜索操作的函数。
-- 此处接受一个参数 key，表示要执行的搜索命令，例如 n 表示下一个，N 表示上一个。
--
-- 总结：better_search 函数通过使用 pcall 捕获错误，并使用 vim.schedule 和 vim.notify 显示错误信息，
-- 从而提升了 Neovim 的搜索体验。它还支持数字前缀，可以重复执行搜索命令。
-- 这个函数的设计简洁而有效，展现了 Lua 的灵活性以及 Neovim API 的强大功能。
function M.better_search(key)
  return function()
    -- pcall 函数的作用是捕获被调用函数中可能发生的错误。
    -- 如果被调用函数执行成功，pcall 返回 true 以及被调用函数的返回值；
    -- 如果发生错误，pcall 返回 false 以及错误信息。
    local searched, error =
      -- (vim.v.count > 0 and vim.v.count or "") .. key:
      -- 构建要执行的搜索命令。vim.v.count 表示在 Normal 模式下输入的数字前缀，用于重复执行命令。
      -- 这段代码实现了如果用户输入了数字前缀，则将数字前缀添加到搜索命令中，例如 3n 表示查找下一个匹配项 3 次。
      -- 如果 vim.v.count 为 0，则使用空字符串，避免影响搜索命令。
      pcall(vim.cmd.normal, { args = { (vim.v.count > 0 and vim.v.count or "") .. key }, bang = true })

    -- 检查搜索命令是否执行成功。如果 searched 返回 false，表示搜索命令执行失败。
    -- 这里 type(error) == "string"，确保错误信息是一个字符串。
    if not searched and type(error) == "string" then
      -- 此处使用了 vim.schedule 函数将错误信息展示给用户。
      -- vim.notify 函数用于显示通知信息；
      -- vim.log.levels.ERROR 表示错误级别；
      -- 使用 vim.schedule 的原因是为了避免在执行 vim.cmd.normal 的过程中直接调用 vim.notify，这可能会导致一些信息。
      vim.schedule(function()
        vim.notify(error, vim.log.levels.ERROR)
      end)
    end
  end
end

function M.toggle_lazy_docker()
  return function()
    require("astrocore").toggle_term_cmd {
      cmd = "lazydocker",
      direction = "float",
      hidden = true,
      on_open = function()
        remove_keymap("t", "<Esc>")
      end,
      on_close = function()
        vim.api.nvim_set_keymap("t", "<Esc>", [[<C-\><C-n>]], { silent = true, noremap = true })
      end,
      on_exit = function() end,
    }
  end
end

function M.toggle_btm()
  return function()
    require("astrocore").toggle_term_cmd {
      cmd = "btm",
      direction = "float",
      hidden = true,
      on_open = function()
        remove_keymap("t", "<Esc>")
      end,
      on_close = function()
        vim.api.nvim_set_keymap("t", "<Esc>", [[<C-\><C-n>]], { silent = true, noremap = true })
      end,
      on_exit = function() end,
    }
  end
end

function M.toggle_lazy_git()
  return function()
    local astrocore = require "astrocore"
    local worktree = astrocore.file_worktree()
    local bufnr = vim.api.nvim_get_current_buf()
    local bufname = vim.api.nvim_buf_get_name(bufnr)
    local start = vim.bo[bufnr].buftype == "" and bufname ~= "" and bufname or vim.uv.cwd()
    local root = worktree and worktree.toplevel or vim.fs.root(start, ".git")
    if not root then
      vim.notify("LazyGit requires a Git repository", vim.log.levels.WARN)
      return
    end

    local flags
    if worktree then
      flags = ("--work-tree=%s --git-dir=%s"):format(
        vim.fn.shellescape(worktree.toplevel),
        vim.fn.shellescape(worktree.gitdir)
      )
    else
      flags = ("--path=%s"):format(vim.fn.shellescape(root))
    end
    astrocore.toggle_term_cmd {
      cmd = "lazygit " .. flags,
      dir = root,
      direction = "float",
      hidden = true,
      on_open = function()
        remove_keymap("t", "<Esc>")
      end,
      on_close = function()
        vim.api.nvim_set_keymap("t", "<Esc>", [[<C-\><C-n>]], { silent = true, noremap = true })
      end,
      on_exit = function() end,
    }
  end
end

return M
