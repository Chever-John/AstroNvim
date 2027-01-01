# Pack-go

说明 [lua/plugins/pack-go.lua](../../lua/plugins/pack-go.lua) 的当前结构与功能。

## 1. 辅助函数

### `set_leetcode_gopls(config, root_dir)`

挂在 `gopls.on_new_config` 上。对 `root_dir` 做判空保护后，将其规范化并与 `vim.fn.stdpath "data" .. "/leetcode"` 比较；命中时关闭 `unusedfunc` 分析，避免 LeetCode 题解文件大量误报未使用函数。

### `preview_stack_trace()`

在 `dap-repl` 缓冲区中绑定为缓冲区局部 `gd`：

1. 读取当前行文本，用模式 `([^%s]+/[^%s]+%.go):(%d+)` 提取文件路径与行号。
2. 切回上方窗口（`:wincmd k`），使用 `vim.cmd.edit(vim.fn.fnameescape(filepath))` 安全打开文件，防止文件名特殊字符导致命令注入或报错。
3. 使用 `vim.api.nvim_win_set_cursor(0, { line_nr, column_nr })` 跳转到对应位置。

## 2. 插件与工具集成

| 模块 | 作用与关键配置 |
| --- | --- |
| `AstroNvim/astrocore` | 将 `.api` 扩展名识别为 `goctl` 文件类型（`commentstring` 在 `astrocore.lua` 设为 `"// %s"`） |
| `AstroNvim/astrolsp` (`gopls`) | 启用 `gofumpt`、`staticcheck`、`completeUnimported`、`semanticTokens`、`inlay hints` 与常用 `analyses`/`codelenses`；`on_attach` 使用 `augroup("pack_go_dap_repl", { clear = true })` 注册 `dap-repl` 跳转映射，并绑定 `<Leader>fi`（`goimpl`）；若服务端未上报 `semanticTokensProvider`，则基于客户端 capabilities 补全 |
| `nvim-treesitter/nvim-treesitter` | 通过 `list_insert_unique` 确保 `go`、`gomod`、`gosum`、`gowork`；启用 `opts.indent.enable = true` 并从 `disable` 列表移除 `go`；使用 `augroup("pack_go_brackets", { clear = true })` 为 Go 缓冲设置插入模式 `[<CR>` / `{<CR>` 自动换行配对 |
| `mason-tool-installer.nvim` | 确保安装 `delve`、`gopls`、`gomodifytags`、`gotests`、`iferr`、`impl`、`goimports` |
| `mfussenegger/nvim-dap` + `nvim-dap-go` | Go 调试支持（`leoluz/nvim-dap-go`） |
| `edolphin-ydf/goimpl.nvim` | `ft = "go"` 按需加载，通过 Telescope 扩展生成/查找接口实现 |
| `olexsmir/gopher.nvim` | `ft = "go"` 按需加载，依赖 `williamboman/mason.nvim`（optional） |
| `nvim-neotest/neotest` + `neotest-go` | Go 测试运行适配器 |
| `chaozwn/goctl.nvim` | 仅在可执行 `goctl` 时启用，绑定 `<Leader>lf` 调用 `:GoctlApiFormat` |
| `stevearc/conform.nvim` | `go = { "goimports", lsp_format = "last" }` |
| `echasnovski/mini.icons` | 自定义 `.go-version` 与 `gotmpl` 图标 |

## 3. 补充知识：`dap-repl`

`dap-repl` 是 DAP（Debug Adapter Protocol）的交互式 REPL 窗口，可在调试暂停时执行表达式、检查变量状态并控制调试流程。在本配置中，进入 `[dap-repl-<id>]` 缓冲区后按 `gd` 可直接跳转至堆栈跟踪行对应的 Go 源码位置。
