# Chever-John AstroNvim

Personal Neovim configuration built on [AstroNvim](https://github.com/AstroNvim/AstroNvim) `v7.x` (`v7.1.3`), targeting Neovim `v0.12.x+`.

For Chinese notes and troubleshooting, see [README-zh.md](README-zh.md).

## Architecture Overview

1. **Bootstrap & Plugin Manager**: `init.lua` → `lua/lazy_setup.lua` (`lazy.nvim` + AstroNvim `v7`)
2. **Community Presets**: `lua/community.lua` (`auto-session-restore`, `leetcode-nvim`, `nvcheatsheet-nvim`, `nvim-lsp-file-operations`)
3. **Core & Mappings**: `lua/mapping.lua`, `lua/utils.lua`, `lua/ui.lua`, `lua/plugins/astrocore.lua`, `lua/plugins/astrolsp.lua`, `lua/plugins/astroui.lua`
4. **Completion, Formatting & Linting**: `saghen/blink.cmp` (`v1.x`) + `LuaSnip` (`snippets/`), `conform.nvim`, `nvim-lint` (replaces `none-ls.nvim` / `mason-null-ls.nvim`)
5. **UI & Workflow**: `oldworld` active theme (`catppuccin`/`tokyonight` lazy-loaded), `heirline` statusline with cached highlight lookups, `nvim-highlight-colors`, `neo-tree`, `telescope`, `diffview`, `noice`, `overseer`, `nvim-dap`
6. **Language Packs**: `lua/plugins/pack-*.lua` covering Bash, Docker, Git, Go, JSON, Lua, Markdown, Proto, Python, SQL, TOML, Vue, XML, YAML
7. **Post-Setup**: `lua/polish.lua` (custom filetypes such as `mdx`, `qmd`, `jsonc`, `gotmpl`, `.env.*`)

## Installation

### 1. Install Neovim and system tools

Install Neovim `v0.12.x` via Homebrew (macOS) or the [official instructions](https://github.com/neovim/neovim/blob/master/INSTALL.md#linux).
See [install-dep.md](install-dep.md) for optional CLI tools (`ripgrep`, `lazygit`, `gdu`, `bottom`, etc.).

### 2. Back up any existing configuration

```shell
mv ~/.config/nvim ~/.config/nvim.bak
mv ~/.local/share/nvim ~/.local/share/nvim.bak
mv ~/.local/state/nvim ~/.local/state/nvim.bak
mv ~/.cache/nvim ~/.cache/nvim.bak
```

### 3. Clone and launch

```shell
git clone https://github.com/Chever-John/AstroNvim.git ~/.config/nvim
nvim
```

## Language Packs

- [pack-go](docs/langs/pack-go.md)
- Other packs live under `lua/plugins/pack-*.lua` (`bash`, `docker`, `git`, `json`, `lua`, `markdown`, `proto`, `python`, `sql`, `toml`, `vue`, `xml`, `yaml`).

## Checks & CI

GitHub Actions (`.github/workflows/ci.yml`) runs on `push` to `main` and on all `pull_request`s:

```shell
selene init.lua lua/
stylua --check init.lua lua/
python3 -m json.tool lazy-lock.json >/dev/null
```

It also validates `snippets/**/*.json` (strict JSON), `.vscode/*.json` (JSONC with comments stripped), conflict markers, and Neovim headless `loadfile` syntax across all Lua files.

## Maintenance Notes

- `saghen/blink.cmp` (`v1.x`) is the sole completion engine with `LuaSnip` preset (`lua/plugins/blink.lua`); `nvim-cmp` and its companion plugins are removed (`cmp-dap` is kept by AstroNvim v7 core via `blink.compat`).
- `nvim-treesitter` uses the `main` branch managed by `AstroCore` (`opts.treesitter`) and requires `tree-sitter-cli` (via Mason or Homebrew).
- `"mason-org/mason.nvim"` / `"mason-org/mason-lspconfig.nvim"` (v2) match AstroNvim v7 core plugin specs.
- AstroLSP v5 delegates to native `vim.lsp.config`; `gopls`, `jsonls`, and `yamlls` use `before_init` instead of `on_new_config`.
- Notifications use `snacks.notifier` (`level = vim.log.levels.WARN`); `snacks.nvim` also enables `scratch`, `gitbrowse`, and `picker` (hybrid with lazy `telescope.nvim`); `which-key.nvim` uses `preset = "helix"`. Indentation uses `guess-indent.nvim` (Go excluded for 4-col hard tabs); `git-blame.nvim` defaults to disabled and lazy-loads on `:GitBlame*`.
- Lazy UX plugins & keymaps (all conflict-free, 0 ms startup regression):
  - `oil.nvim` (`-`), `tiny-inline-diagnostic.nvim` (`LspAttach`, `virtual_text = false`), `quicker.nvim` (`<Leader>xQ` / `<Leader>xL`, `>` / `<` in `qf`), `multicursor.nvim` (`<C-n>`, `<Leader>M{j,k,n,p,x,a,t}`)
  - `codediff.nvim` (`<Leader>gD` live review, `<Leader>gL` history), `nvim-dap-view` (replaces `nvim-dap-ui`, `<Leader>du` toggle, `<Leader>dw` watch), `dmtrKovalenko/fff` (`<Leader>fd` files, `<Leader>fz` fuzzy/plain grep), `treewalker.nvim` (`<M-hjkl>` move, `<M-HJKL>` swap)
  - `goplements.nvim` (`<Leader>le` toggle Go interface annotations), `godoc.nvim` (`<Leader>fD` search via `snacks`), `atlas.nvim` (`<Leader>ga` dashboard, `<Leader>gR` review), `mdkite.nvim` + `kitehost.nvim` (replaces `markdown-preview.nvim`, `<Leader>lz` toggle, `<Leader>lZ` stop)
  - `snacks.scratch` (`<Leader>.` toggle, `<Leader>f.` select), `snacks.gitbrowse` (`<Leader>go` `n`/`x`)
- On Neovim `0.11+`, commenting uses built-in `gc`/`gcc` (`Comment.nvim` is disabled by AstroNvim core); `<C-_>` is mapped in `lua/mapping.lua`.
- See [AGENTS.md](AGENTS.md) for repository conventions and local validation commands.
