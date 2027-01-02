# AGENTS.md

Repository guidance for AI coding agents working in `Chever-John/AstroNvim`.

## Runtime & Architecture Constraints

- Base framework: AstroNvim `v5.2.6` on Neovim `v0.12.x` (supports `v0.10+` where guarded).
- Completion engine: `hrsh7th/nvim-cmp` via `astrocommunity.completion.nvim-cmp` (do not re-enable `blink.cmp`).
- Keep `nvim-treesitter` on the `master` branch (`main = "nvim-treesitter.configs"`) until AstroNvim migrates and an explicit upgrade PR covers textobjects/context/rainbow compatibility.
- Keep `"williamboman/mason.nvim"` as the spec reference while AstroNvim `v5.2.6` core files still hardcode that repository name.
- Commenting on Neovim `0.11+` uses built-in `gc`/`gcc` (`Comment.nvim` is disabled by AstroNvim core). Custom `<C-_>` mapping lives in `lua/mapping.lua`; `goctl` `commentstring` lives in `lua/plugins/astrocore.lua`.
- Notifications use `snacks.notifier` (`lua/plugins/snacks.lua`, `level = vim.log.levels.WARN`; `nvim-notify` removed). Indentation detection uses AstroNvim built-in `guess-indent.nvim` (`vim-sleuth` removed; Go 4-column hard tabs live in `lua/plugins/pack-go.lua`). `git-blame.nvim` defaults to disabled and lazy-loads via `:GitBlame*` commands.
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
