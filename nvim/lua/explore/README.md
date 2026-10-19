# explore — where this file sits

`<leader>e` opens a focused float with the tree of the current working directory, the directories on the way to the current file unfolded and the cursor on the file. It answers one question, "where am I relative to the cwd", as a picture; finding files stays with `:find`.

| Key | Action |
|-----|--------|
| `<CR>` | on a file: open it and close; on a directory: fold or unfold it |
| `/` | fzf over every file under the cwd (`fd`, so fzf's expressions apply); the pick is revealed in the tree, not opened |
| `y` | yank the path relative to the cwd |
| `q` / `<Esc>` | close |

The listing comes from `fd`, so hidden and gitignored entries are left out, the same rule `:find` follows. Directories sort first.

The float is `diff/window.lua`, the yank is `diff/register.lua`; the module adds the tree and the keys. Its drive lives in `spec/drives/` and runs with the diff suite: `lua/diff/spec/run.sh`.
