# explore — where this file sits

The tree of the current working directory, the directories on the way to the current file unfolded and the cursor on the file. It answers one question, "where am I relative to the cwd", as a picture; finding files stays with `find`.

## Two modes

| Key | Mode | Window |
|-----|------|--------|
| `<leader>e` | float | a focused float at the cursor; it closes when you open a file or leave it |
| `<leader>E` | fixed | a full-height split on the far left, 40 columns, one per tabpage; it stays until `q` or `<Esc>` |

Fixed does not follow the buffer on its own. `<leader>E` from a file moves the tree to that file; from inside the tree it moves it to the file you came from. Pressed inside the float, `<leader>E` turns it into the fixed tree.

## Keys

The same in both modes, and both name them: the float in its footer, the fixed tree in the status line while it has the focus. The status line spans the screen (`laststatus=3`), which gives the keys the room a 40-column window does not have; leave the tree and the status line is the buffer's again. On a screen narrower than the keys, the end of the line is cut.

| Key | Action |
|-----|--------|
| `<CR>` | on a file: open it in the window you came from; on a directory: fold or unfold it |
| `/` | `find` under the cwd: fuzzy, `ctrl-r` for regex; the pick is revealed in the tree, not opened |
| `f` | `find` only under the directory on the cursor line; on a file, the directory that holds it |
| `s` | `grep` under that same directory; the pick is opened in the window you came from |
| `h` | hidden files on or off; the title ends in `· hidden on` while they are shown |
| `y` | yank the path relative to the cwd |
| `q` / `<Esc>` | close |

`/` and `f` are one picker with two scopes. The window is the context: `f` and `s` take their directory from the cursor line, nothing is typed to name it, and the picker's title says which directory it searches.

`h` is the switch in `hidden`, the same one `ctrl-h` flips in the find and grep pickers: what the tree shows is what they list and search. Flip it in a picker, or in the float over it, and the fixed tree follows.

A file opened from the tree, by `<CR>` or by a pick, goes to the window you came from. When the fixed tree is the only window left, the file gets a new window beside it and the tree takes its 40 columns back; `q` there leaves an empty window. A picker that is cancelled leaves you in the fixed tree.

The listing comes from `fd`, so gitignored entries are left out, and hidden ones until `h`. Directories sort first.

## Layout

| File | Purpose |
|------|---------|
| `init.lua` | the tree and the keys; it draws through a window host and knows no mode |
| `fixed.lua` | the fixed host: one split, reused while it is open; title in the winbar, keys in its status line |
| `spec/drives/` | `explore.lua` drives the float, `fixed.lua` the split; both run with the diff suite, `lua/diff/spec/run.sh` |

The float host is `diff/window.lua`. A host is `open(source_window, lnum, lines, { title, footer, keys })` returning `show` and `close`. Neither host decides where a file opens: that is `file_window`, so the float closes when the focus leaves it and the fixed tree stays, without the tree knowing which one it is drawn in. `find` and `grep` each run in the directory they search, so the picks come back relative to it; the yank is `diff/register.lua`.
