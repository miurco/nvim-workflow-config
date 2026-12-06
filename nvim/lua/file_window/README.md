# file_window — the window a file opens in

A pick in find or grep, a jump from the quickfix list, `<CR>` in the tree: each opens a file. Not every window can take it. A float is a layer over the text, the quickfix list is a list, and the fixed tree is fixed to its buffer. This module answers *which window takes the file*, the same way for everyone who opens one.

| Call | Does |
|------|------|
| `find()` | the window, or nil when there is none |
| `enter()` | goes to it; when there is none, makes one on the far right |
| `edit(path)` | `enter()`, then `:edit` |

A window takes files when it is part of the layout, so not a float, the quickfix list or a preview, and is not fixed to its buffer with `winfixbuf`.

`find()` looks where you are first, then at the last file window you were in on this tabpage, then at any other on it. So a file opened from the tree lands in the window you came from, also after a float was opened and closed in between.

## Layout

| File | Purpose |
|------|---------|
| `init.lua` | the three calls, and the one autocommand that remembers the last file window of each tabpage |
| `spec/drives/file_window.lua` | the drive; runs with the diff suite, `lua/diff/spec/run.sh` |

Used by `find`, `grep` and `explore`; it requires none of them.
