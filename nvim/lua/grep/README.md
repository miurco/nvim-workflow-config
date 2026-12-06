# grep — text in files, live

`<leader>/` or `:Grep [text]` opens a float with a prompt; every keystroke runs `rg` with what you typed and lists the matches as `file:line:column:text`. The right pane previews the match under the cursor. Visual `<leader>/` greps the selection as literal text.

| Key | Action |
|-----|--------|
| `enter` | open the match |
| `tab` | mark; `enter` with several marked fills the quickfix list and opens the first |
| `ctrl-h` | hidden files on or off |
| `<Esc>` | close |

The footer names these keys and says whether hidden files are on. The text is a regex in rg's dialect and ignores case. An empty prompt searches nothing. A pick opens in the window you came from (`file_window`), also when the picker was started inside the fixed tree.

## Where it searches

The cwd, unless a caller names a directory: `s` in the tree greps under the directory on the cursor line. The float's title says which directory it is. `rg` runs in that directory, so the matches are relative to it and nothing above it can match.

Hidden files follow the one switch in `hidden`, shared with find and the tree. Gitignored files are left out.

## Layout

| File | Purpose |
|------|---------|
| `init.lua` | the picker, `:Grep`, `<leader>/`; `open(query, directory)` is the same picker for another caller |
| `rg.lua` | the shell line that searches, and the escaping that makes a selection literal |
| `spec/drives/grep.lua` | the drive; runs with the diff suite, `lua/diff/spec/run.sh` |

The float is `fzf.lua`, in the look of `diff/window.lua`. fzf's own matching is off: `rg` finds, fzf only draws. The drive stubs fzf, so `ctrl-h` and the look of the picker are checked by eye.
