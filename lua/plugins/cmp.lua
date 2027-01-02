local function tailwind(entry, item)
  local entryItem = entry:get_completion_item()
  local color = entryItem.documentation

  if color and type(color) == "string" and color:match "^#%x%x%x%x%x%x$" then
    local hl = "hex-" .. color:sub(2)

    if next(vim.api.nvim_get_hl(0, { name = hl })) == nil then
      vim.api.nvim_set_hl(0, hl, { fg = color })
    end

    item.kind = " 󱓻 "
    item.kind_hl_group = hl
  end
end

local function mapping()
  local cmp = require "cmp"
  local luasnip = require "luasnip"

  local function jump_snippet(direction)
    if luasnip.jumpable(direction) then
      luasnip.jump(direction)
    elseif vim.snippet
      and type(vim.snippet.active) == "function"
      and vim.snippet.active { direction = direction }
    then
      vim.snippet.jump(direction)
    end
  end

  return {
    ["<CR>"] = cmp.config.disable,
    -- ctrl + e close cmp window
    -- <C-n> and <C-p> for navigating snippets
    ["<C-N>"] = cmp.mapping(function() jump_snippet(1) end, { "i", "s" }),
    ["<C-P>"] = cmp.mapping(function() jump_snippet(-1) end, { "i", "s" }),
    ["<C-K>"] = cmp.mapping(function() cmp.select_prev_item { behavior = cmp.SelectBehavior.Select } end, { "i", "s" }),
    ["<C-J>"] = cmp.mapping(function()
      if cmp.visible() then
        cmp.select_next_item { behavior = cmp.SelectBehavior.Select }
      else
        cmp.complete()
      end
    end, { "i", "s" }),
    ["<Tab>"] = cmp.mapping(function(fallback)
      -- get current mode
      local mode = vim.api.nvim_get_mode().mode
      if cmp.visible() then
        if mode == "c" then
          cmp.confirm { select = true }
        else
          cmp.confirm { behavior = cmp.ConfirmBehavior.Replace, select = true }
        end
      elseif mode ~= "c" and luasnip.expand_or_jumpable() then
        luasnip.expand_or_jump()
      elseif
        mode ~= "c"
        and vim.snippet
        and type(vim.snippet.active) == "function"
        and vim.snippet.active { direction = 1 }
      then
        vim.snippet.jump(1)
      else
        fallback()
      end
    end, { "i", "s", "c" }),
    ["<S-Tab>"] = cmp.config.disable,
  }
end

local function cmdline_mapping()
  local cmp = require "cmp"
  return {
    ["<C-K>"] = cmp.mapping(function()
      if cmp.visible() then
        cmp.select_prev_item { behavior = cmp.SelectBehavior.Select }
      else
        cmp.complete()
      end
    end, { "c" }),
    ["<C-J>"] = cmp.mapping(function()
      if cmp.visible() then
        cmp.select_next_item { behavior = cmp.SelectBehavior.Select }
      else
        cmp.complete()
      end
    end, { "c" }),
    ["<C-P>"] = cmp.mapping(function(fallback)
      if cmp.visible() then
        cmp.select_prev_item { behavior = cmp.SelectBehavior.Select }
      else
        fallback()
      end
    end, { "c" }),
    ["<C-N>"] = cmp.mapping(function(fallback)
      if cmp.visible() then
        cmp.select_next_item { behavior = cmp.SelectBehavior.Select }
      else
        fallback()
      end
    end, { "c" }),
    ["<Tab>"] = cmp.mapping(function(fallback)
      if cmp.visible() then
        cmp.confirm { select = true }
      else
        fallback()
      end
    end, { "c" }),
    ["<S-Tab>"] = cmp.mapping(function(fallback)
      if cmp.visible() then
        cmp.select_prev_item { behavior = cmp.SelectBehavior.Select }
      else
        fallback()
      end
    end, { "c" }),
  }
end

---@type LazySpec
return {
  "hrsh7th/nvim-cmp",
  specs = {
    {
      "hrsh7th/cmp-cmdline",
      keys = { ":", "/", "?" }, -- lazy load cmp on more keys along with insert mode
      opts = function()
        local cmp = require "cmp"
        local search_opts = {
          mapping = cmdline_mapping(),
          sources = {
            { name = "buffer" },
          },
        }
        return {
          vim.tbl_extend("force", { type = "/" }, search_opts),
          vim.tbl_extend("force", { type = "?" }, search_opts),
          {
            type = ":",
            mapping = cmdline_mapping(),
            sources = cmp.config.sources({
              { name = "path" },
            }, {
              {
                name = "cmdline",
                option = {
                  ignore_cmds = { "Man", "!" },
                },
              },
            }),
          },
        }
      end,
      config = function(_, opts)
        local cmp = require "cmp"
        vim.tbl_map(function(val) cmp.setup.cmdline(val.type, val) end, opts)
      end,
    },
    "AstroNvim/astroui",
  },
  opts = function(_, opts)
    opts.sources = opts.sources or {}
    local has_luasnip = vim.iter(opts.sources):any(function(source)
      return source.name == "luasnip"
    end)
    if not has_luasnip then
      table.insert(opts.sources, { name = "luasnip", priority = 750 })
    end

    return require("astrocore").extend_tbl(opts, {
      completion = {
        completeopt = "menu,menuone,preview,noinsert",
      },
      mapping = mapping(),
      experimental = {
        ghost_text = true,
      },
      formatting = {
        expandable_indicator = true,
        format = function(entry, item)
          local str = require "cmp.utils.str"
          local widths = {
            abbr = vim.g.cmp_widths and vim.g.cmp_widths.abbr or 30,
            menu = vim.g.cmp_widths and vim.g.cmp_widths.menu or 30,
          }
          for key, width in pairs(widths) do
            if item[key] and vim.fn.strdisplaywidth(str.trim(item[key])) > width then
              item[key] = vim.fn.strcharpart(str.trim(item[key]), 0, width - 1) .. "…"
            end
          end

          local mini_icons_ok, mini_icons = pcall(require, "mini.icons")
          if mini_icons_ok then
            local icon, hl = mini_icons.get("lsp", item.kind or "")
            if icon then
              item.kind = " " .. icon .. " "
              item.kind_hl_group = hl
            end
          end
          tailwind(entry, item)

          return item
        end,

        fields = { "kind", "abbr", "menu" },
      },
      window = {
        completion = {
          scrollbar = false,
          winhighlight = "Normal:CmpDocumentation,CursorLine:PmenuSel,Search:None,FloatBorder:CmpDocumentationBorder",
          border = "rounded",
        },
        documentation = {
          border = "rounded",
          winhighlight = "Normal:CmpDocumentation,FloatBorder:CmpDocumentationBorder",
        },
      },
    })
  end,
}
