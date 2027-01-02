# AGENTS.md

Repository guidance for AI coding agents working in `Chever-John/AstroNvim`.

## Runtime & Architecture Constraints

- Base framework: AstroNvim `v7.x` (`v7.1.3`) on Neovim `v0.12.x+` (AstroNvim v7 drops Neovim `< 0.12`).
- Completion engine: AstroNvim v7 built-in `saghen/blink.cmp` (`v1.x`) + `LuaSnip` preset (`lua/plugins/blink.lua`); `astrocommunity.completion.nvim-cmp` and `lua/plugins/cmp.lua` are removed. `rcarriga/cmp-dap` is retained by AstroNvim v7 core `dap.lua` via `saghen/blink.compat`.
- Treesitter: `nvim-treesitter` uses the `main` branch managed by `AstroCore` (`opts.treesitter`, with `opts_extend = { "treesitter.ensure_installed" }`). Requires `tree-sitter-cli` (declared in `mason-tool-installer`). Do not add `jsonc` to `ensure_installed` (removed as a standalone parser in `main`).
- Mason: use `"mason-org/mason.nvim"` / `"mason-org/mason-lspconfig.nvim"` (v2) to match AstroNvim v7 core specs.
- LSP: AstroLSP v5 delegates to native `vim.lsp.config(server, config)`; use `before_init` instead of deprecated `on_new_config`.
- Commenting on Neovim `0.11+` uses built-in `gc`/`gcc` (`Comment.nvim` is disabled by AstroNvim core). Custom `<C-_>` mapping lives in `lua/mapping.lua`; `goctl` `commentstring` lives in `lua/plugins/astrocore.lua`.
- Notifications use `snacks.notifier` (`lua/plugins/snacks.lua`, `level = vim.log.levels.WARN`; `nvim-notify` removed). `snacks.nvim` also enables `scratch` (`<Leader>.`, `<Leader>f.`), `gitbrowse` (`<Leader>go`), and `picker` (hybrid with lazy `telescope.nvim`). `which-key.nvim` uses `preset = "helix"`. Indentation detection uses AstroNvim built-in `guess-indent.nvim` (`vim-sleuth` removed; Go 4-column hard tabs live in `lua/plugins/pack-go.lua`). `git-blame.nvim` defaults to disabled and lazy-loads via `:GitBlame*` commands.
- Modern UX plugins must remain strictly lazy-loaded (`cmd` / `ft` / `event` / `astrocore` key specs) so 0-argument startup stays lean: `oil.nvim` (`-`), `tiny-inline-diagnostic.nvim` (`LspAttach`, native `virtual_text = false`), `quicker.nvim` (`ft = qf`, `<Leader>xQ`/`<Leader>xL`), `multicursor.nvim` (`branch = 1.0`, `<C-n>`/`<Leader>M*`), `codediff.nvim` (`<Leader>gD`/`<Leader>gL`), `nvim-dap-view` (replaces disabled `nvim-dap-ui`, `<Leader>du`/`<Leader>dw`), `dmtrKovalenko/fff` (`<Leader>fd`/`<Leader>fz`; never bind bare `ff`/`fg`/`fw`), `treewalker.nvim` (`<M-hjkl>`/`<M-HJKL>`), `goplements.nvim` (`ft = go`, `<Leader>le`, plural `:Goplements*`), `godoc.nvim` (`<Leader>fD`, `snacks` picker), `atlas.nvim` (`<Leader>ga`/`<Leader>gR`), and `mdkite.nvim` + `kitehost.nvim` (replaces `markdown-preview.nvim`, `<Leader>lz`/`<Leader>lZ`).
- Do not modify `~/.local/share/nvim/lazy/` checkouts or run destructive `:Lazy clean` during automated tasks.

## Formatting, Linting & Checks

- Style config: `stylua.toml` (`collapse_simple_statement = "Never"` so formatting agrees with `selene`'s default `multiple_statements` rule).
- Lint config: `selene.toml` + `neovim.yml` (`base: lua51`; note `table.unpack` triggers `incorrect_standard_library_use` in `selene`).
- Run before finishing any change:
  - `git diff --check`
  - `selene init.lua lua/` (target: `0 errors`, `0 warnings`, `0 parse errors`)
  - `stylua --check init.lua lua/`
  - Strict JSON check on `lazy-lock.json` and `snippets/**/*.json`; comment-stripping JSONC check on `.vscode/*.json`
  - `luac -p` and Neovim headless `loadfile` smoke check on modified/all Lua files under `init.lua` and `lua/`
- Startup check (delete `/tmp/*.log` afterwards):
  - `nvim --headless --startuptime /tmp/nvim-su.log +qa`

## Git & Workspace Hygiene

- Repo-local author: `Chever John <cheverjonathan@gmail.com>`.
- Conventional commit messages in English imperative mood; do not use double quotes (`"`) in commit subject/body/footer.
- Never stage, commit, or delete untracked `project-health-report.html` (ignored via `.gitignore`).
- Never force-push or touch unrelated branches; prefer small, topic-scoped commits.
