# buffers — the open buffers, in a picker

`<leader>b` or `:Buffers` opens a float listing the buffers you have open. Type to narrow it by name; the right pane previews the file at the line you left it on.

| Key | Action |
|-----|--------|
| `<CR>` | show the buffer in the window you came from |
| `ctrl-v` | show it in a vertical split |
| `ctrl-x` | show it in a horizontal split |
| `<Esc>` | close |

The footer names these keys. The same line is what `<leader>?` lists for this picker.

## The list

Listed buffers only, the ones `:ls` shows. Most recently used first, so `<leader>b` `<CR>` is the buffer you were in before this one. The buffer you are in comes last: you rarely pick it, and with a split key it is still there to open twice.

A buffer with unsaved changes is marked `[+]`. One without a name reads `[No Name]`.

The preview is `bat` on the file, so it shows what is on disk, not the unsaved text, and stays empty for a buffer that is not a file.

## Where the pick shows

In the window `file_window` names: the one you are in, or the one you came from when the picker was started inside the fixed tree. A split key splits that window.

## How it is built

| File | Purpose |
|------|---------|
| `init.lua` | the picker, what each key does with the pick, `:Buffers`, `<leader>b` |
| `lines.lua` | the buffers as fzf lines, in order; pure |
| `spec/drives/buffers.lua` | the drive; runs with the diff suite, `lua/diff/spec/run.sh` |

Each line is `number`, `line`, `path` and `name`, tab separated; fzf shows and matches the name only, the preview reads the path and the line, and the pick is taken by its number.

The float is `fzf.lua`, in the look of `diff/window.lua`. The drive stubs fzf, so the keys inside the picker and its look are checked by eye.

## Requires

`fzf` and `bat` on `PATH`; `file_window` and `shortcuts`.
