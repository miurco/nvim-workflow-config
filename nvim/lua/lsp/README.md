# lsp — language servers, the way Neovim ships them

A language server starts when you open a file of its language. The keys are Neovim's own, and nothing of ours sits in front of them. No plugin: `vim.lsp.enable`, one file per server in Neovim's own `lsp/` folder, and one `LspAttach` handler.

Loaded from `nvim/init.lua` with `require('lsp')`.

## Servers

| Language | Server | Needs on `PATH` | Starts |
|----------|--------|-----------------|--------|
| bash, sh | `bashls` | `bash-language-server` | with the file |
| C, C++ | `clangd` | `clangd` | with the file |
| Dockerfile | `docker_language_server` | `docker-language-server` | with the file |
| Go | `gopls` | `gopls`, and `go` itself | with the file |
| Kotlin | `kotlin_language_server` | `kotlin-lsp` | with the file |
| Python | `pyright` | `pyright-langserver` | with the file |
| Rust | `rust_analyzer` | `rust-analyzer` | with the file |
| TypeScript, JavaScript | `ts_ls` | `typescript-language-server` | with the file |
| Lua | `lua_ls` | `lua-language-server` | after `:lsp enable lua_ls` |
| Java | `jdtls` | `jdtls` | after `:lsp enable jdtls` |

Each server is `nvim/lsp/<server>.lua`. The ones that start with the file are named in `STARTS_WITH_ITS_FILETYPE`, in `init.lua`.

## One file per language

`nvim/lsp/<server>.lua` returns what Neovim needs to start the server: `cmd`, `filetypes`, `root_markers`. Nothing else is required. `settings` go in the same file, and only when the server's own defaults are not what you want.

A new language is that one file, and its name in `STARTS_WITH_ITS_FILETYPE` if it should start by itself.

## Keys

Neovim's own, as they come:

| Key | Does |
|-----|------|
| `K` | what is under the cursor |
| `CTRL-]` | go to the definition; `CTRL-T` comes back |
| `grr` | references |
| `gri` | implementations |
| `grt` | type definition |
| `grn` | rename |
| `gra` | code action |
| `grx` | run the code lens |
| `gO` | symbols of the document |
| `CTRL-S` | signature help, in insert mode |
| `gq` | format what a motion covers, when the server formats ranges |
| `]d` `[d` | next / previous diagnostic |
| `CTRL-W d` | the diagnostic under the cursor |

Ours, set in a buffer when a server attaches to it. They take no key that Neovim or this config already uses:

| Key | Does |
|-----|------|
| `gd` | go to the definition, the same jump as `CTRL-]` |
| `gD` | go to the declaration |
| `<leader>f` | format the document |
| `<leader>ws` | search the workspace symbols |
| `<leader>th` | inlay hints, on / off |

`<leader>?` lists both under `lsp`.

## When a server attaches

- The completion menu opens after one of the server's trigger characters, a dot for one. `completeopt` in `config/options.lua` keeps anything from being preselected.
- The symbol under the cursor is highlighted wherever it occurs, once the cursor rests.
- Colours stay with treesitter: the server's semantic tokens are turned off.

## Commands

Neovim's own: `:lsp enable`, `:lsp disable`, `:lsp restart`, `:lsp stop`, each with a server name, and `:checkhealth vim.lsp`.

Ours: `:LspLog` opens the log and `:LspLogPath` says where it is. The log level is `TRACE`.

`config/commands.lua` still holds the older `:LspInfo`, `:LspClients`, `:LspStart`, `:LspStop` and `:LspRestart`.

## How it is built

| File | Purpose |
|------|---------|
| `nvim/lsp/<server>.lua` | one server: how it starts, for which filetypes, its settings |
| `init.lua` | the servers that start with their filetype |
| `on_attach.lua` | what happens in a buffer when a server attaches |
| `keys.lua` | Neovim's keys as the shortcuts page lists them, and ours |
| `log.lua` | the log level, `:LspLog`, `:LspLogPath` |
| `spec/drives/lsp.lua` | the drive; runs with the diff suite, `lua/diff/spec/run.sh` |

The server in the drive is a stand-in. The real servers are checked by hand: open a file of each language and press `K`.

## Requires

The servers above on `PATH`; `shortcuts`.
