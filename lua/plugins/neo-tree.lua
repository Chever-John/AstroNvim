local utils = require "utils"
local get_path_type = utils.get_path_type
local get_extension = utils.get_extension
local get_filename_without_extension = utils.get_filename_without_extension
local get_immediate_parent_directory = utils.get_immediate_parent_directory
local write_to_file = utils.write_to_file
local select_ui = utils.select_ui
local insert_to_file_first_line = utils.insert_to_file_first_line
local get_parent_directory = utils.get_parent_directory

local file_exists = utils.file_exists
local remove_lsp_cwd = utils.remove_lsp_cwd
local get_lsp_root_dir = utils.get_lsp_root_dir

-- neo-tree inputs.input 的回调在取消时收到 nil，且用户可能输入 N，统一在这里判断
local function input_confirmed(value)
  return type(value) == "string" and value:lower():sub(1, 1) == "y"
end

local function edit_file(path)
  vim.cmd.edit(vim.fn.fnameescape(path))
end

local file_extension_mapping = {
  go = function(file_path)
    local parent_name = get_immediate_parent_directory(file_path)
    if parent_name == nil then
      parent_name = "main"
    end
    write_to_file(file_path, "package " .. parent_name .. "\n")
  end,
  api = function(file_path)
    write_to_file(file_path, 'syntax = "v1"')
  end,
  proto = function(file_path)
    write_to_file(file_path, 'syntax = "proto3";\nimport "buf/validate/validate.proto";\n')
  end,
  rs = function(path)
    local parent_name = get_immediate_parent_directory(path)
    local relative_path = remove_lsp_cwd(path, "rust-analyzer")
    local inputs = require "neo-tree.ui.inputs"

    if relative_path and string.find(relative_path, "^/src/") and parent_name == "src" then
      local root_dir = get_lsp_root_dir "rust-analyzer"
      if root_dir ~= nil then
        local lib_path = root_dir .. "/src/lib.rs"
        local main_path = root_dir .. "/src/main.rs"
        local filename = get_filename_without_extension(path)

        if filename ~= "lib" and filename ~= "main" then
          local selections = {
            ["lib"] = "src/lib.rs",
            ["main"] = "src/main.rs",
          }
          select_ui(selections, "Attach File to Module:", function(select)
            if not select then
              return
            end
            if select == "src/lib.rs" then
              if not file_exists(lib_path) then
                inputs.input("Create `src/lib.rs` (Y/N): ", "Y", function(value)
                  if not input_confirmed(value) then
                    return
                  end
                  write_to_file(lib_path, "mod " .. filename .. ";\n")
                  edit_file(lib_path)
                end)
              else
                insert_to_file_first_line(lib_path, "mod " .. filename .. ";\n")
                edit_file(lib_path)
              end
            elseif select == "src/main.rs" then
              if not file_exists(main_path) then
                inputs.input("Create `src/main.rs` (Y/N): ", "Y", function(value)
                  if not input_confirmed(value) then
                    return
                  end
                  write_to_file(main_path, "mod " .. filename .. ";\n")
                  edit_file(main_path)
                end)
              else
                insert_to_file_first_line(main_path, "mod " .. filename .. ";\n")
                edit_file(main_path)
              end
            end
          end)
        end
      end
    elseif relative_path and string.find(relative_path, "^/src/") then
      local filename = get_filename_without_extension(path)
      local mod_path = get_parent_directory(path) .. "/mod.rs"
      if filename == "mod" then
        return
      else
        inputs.input("Attach file to `mod.rs` (Y/N): ", nil, function(value)
          if input_confirmed(value) then
            if not file_exists(mod_path) then
              inputs.input("Create `mod.rs` (Y/N): ", nil, function(create_value)
                if not input_confirmed(create_value) then
                  return
                end
                write_to_file(mod_path, "mod " .. filename .. ";\n")
                -- If a window for this mod_path already exists, refresh it
                vim.schedule(function()
                  edit_file(mod_path)
                end)
              end)
            else
              insert_to_file_first_line(mod_path, "mod " .. filename .. ";\n")
              -- If a window for this mod_path already exists, refresh it
              vim.schedule(function()
                edit_file(mod_path)
              end)
            end
          end
        end)
      end
    end
  end,
}

-- 以参数数组方式调用系统回收站命令，绕过 shell，避免特殊字符路径被解析/注入
local function trash_command(path)
  if vim.fn.executable "trash" == 1 then
    return { "trash", path }
  elseif vim.fn.executable "trash-put" == 1 then
    return { "trash-put", path }
  elseif vim.fn.executable "gio" == 1 then
    return { "gio", "trash", path }
  end
  return nil
end

local function trash_path(path, on_done)
  local cmd = trash_command(path)
  if not cmd then
    vim.notify("No trash command found (install trash, trash-cli, or gio)", vim.log.levels.ERROR)
    if on_done then
      on_done(false)
    end
    return
  end
  local started, err = pcall(
    vim.system,
    cmd,
    { text = true },
    vim.schedule_wrap(function(obj)
      if obj.code ~= 0 then
        local detail = (obj.stderr and obj.stderr ~= "") and (": " .. vim.trim(obj.stderr)) or ""
        vim.notify("Failed to trash: " .. path .. detail, vim.log.levels.ERROR)
      end
      if on_done then
        on_done(obj.code == 0)
      end
    end)
  )
  if not started then
    vim.notify("Failed to trash: " .. path .. ": " .. tostring(err), vim.log.levels.ERROR)
    if on_done then
      on_done(false)
    end
  end
end

-- Trash the target
local function trash(state)
  local node = state.tree:get_node()
  if node.type == "message" then
    return
  end

  local _, name = require("neo-tree.utils").split_path(node.path)

  local msg = string.format("Are you sure you want to trash '%s' in Normal mode?", name)

  require("neo-tree.ui.inputs").confirm(msg, function(confirmed)
    if not confirmed then
      return
    end

    trash_path(node.path, function()
      require("neo-tree.sources.manager").refresh(state)
    end)
  end)
end

-- Trash the selections (visual mode)
local function trash_visual(state, selected_nodes)
  local paths_to_trash = {}

  for _, node in ipairs(selected_nodes) do
    if node.type ~= "message" then
      table.insert(paths_to_trash, node.path)
    end
  end

  if #paths_to_trash == 0 then
    return
  end

  local msg = "Are you sure you want to trash " .. #paths_to_trash .. " items in visual mode?"

  require("neo-tree.ui.inputs").confirm(msg, function(confirmed)
    if not confirmed then
      return
    end

    local remaining = #paths_to_trash
    for _, path in ipairs(paths_to_trash) do
      trash_path(path, function()
        remaining = remaining - 1
        if remaining == 0 then
          require("neo-tree.sources.manager").refresh(state)
        end
      end)
    end
  end)
end

---@type LazySpec
return {
  "nvim-neo-tree/neo-tree.nvim",
  opts = function(_, opts)
    local neo_tree_events = require "neo-tree.events"
    return require("astrocore").extend_tbl(opts, {
      window = {
        mappings = {
          ["d"] = "trash",
          ["m"] = "rename",
        },
      },
      commands = {
        trash = trash,
        trash_visual = trash_visual,
      },
      open_files_do_not_replace_types = { "terminal", "Trouble", "trouble", "qf", "Outline" },
      event_handlers = {
        {
          event = neo_tree_events.FILE_ADDED,
          handler = function(file_path)
            local file_type = get_path_type(file_path)

            if file_type and file_type == "file" then
              local file_extension = get_extension(file_path)
              if file_extension ~= "" then
                local language_mapping = file_extension_mapping[file_extension]
                if language_mapping then
                  pcall(language_mapping, file_path)
                end
              end
            end
          end,
        },
      },
      close_if_last_window = true,
      enable_diagnostics = true,
      popup_border_style = "rounded",
      sources = {
        "filesystem",
      },
      source_selector = {
        winbar = false,
      },
      filesystem = {
        filtered_items = {
          always_show = { ".github", ".gitignore" },
          hide_dotfiles = false,
          hide_gitignored = false,
          hide_by_name = {
            ".git",
            -- "node_modules",
          },
          never_show = {
            ".DS_Store",
            "thumbs.db",
          },
        },
      },
    })
  end,
}
