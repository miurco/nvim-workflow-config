# diff/spec — how the module is developed

Run everything from `nvim/`:

```
lua/diff/spec/run.sh
```

About a minute and a half. It needs `git`, `fd`, `rg`, `fzf`, `bat`, `delta`, `zip` and `unzip` on `PATH`, because some checks run the very shell lines the modules run. Prints one `ok` or `FAIL` line per check, `all green` at the end, exit code 1 on any failure. Nothing touches your repositories: the script builds a throwaway one in a temp directory and deletes it afterwards.

## Two kinds of check

| Kind | Where | Needs | Runs in |
|------|-------|-------|---------|
| pure cases | `hunks_spec.lua` | nothing: two strings in, a table out | `nvim -l`, one second |
| drives | `lua/*/spec/drives/*.lua` | a buffer, a git repository, the keys | headless Neovim, a few seconds each |

The pure cases are the inner loop: `hunks.lua` and `jump.lua` are written so that every rule about hunks (which sign, which line, which base range) can be checked with no editor and no git. Change a rule there first, watch the case fail, then make it pass.

The drives are the outer loop: each one plays the keys a user would press and checks what the editor shows. They catch wiring mistakes the pure cases cannot see, such as an autocommand receiving an argument it did not expect or a function defined below its first use.

## The throwaway repository

`run.sh` creates it fresh every run:

```
f.txt   commit "init"    tag v1    one / two / three / four
f.txt   commit "second"  HEAD      one / TWO / three / four
```

So against `HEAD` the file is clean, against `v1` line 2 differs, and `git log -L2,2:f.txt` lists two commits. Every drive starts from this and edits the buffer in memory to make the hunks it needs.

Each drive also gets an empty state directory of its own (`XDG_STATE_HOME`), so the hidden switch starts off and no drive can flip yours.

## Writing a drive

```lua
local h = require('diff.spec.harness')
require('diff')

h.open('f.txt')
h.set_lines({ 'one', 'two!', 'three', 'four' })
vim.api.nvim_win_set_cursor(0, { 2, 0 })
h.press(' hp')
h.check('opens on the hunk', h.float_title(), 'hunk 1 of 1 · HEAD')

h.finish()
```

`harness.lua` has the few helpers the drives share: `press`, `wait`, `open`, `set_lines`, `lines`, `signs`, `float`, `float_title`, `float_lines`, `without_colour`, `last_message`, `git`, `check`, `finish`. `check` compares with `vim.deep_equal` and prints the diff on failure; `finish` exits with the right code. One drive per behaviour, named for it.

Two things to know when a drive misbehaves:

- `nvim_buf_set_lines` does not fire `TextChanged`, so signs are not redrawn by `set_lines`. Use `:silent write` (fires `BufWritePost`) or `doautocmd TextChanged` when a drive needs the gutter itself. The hunk window diffs afresh when it opens, so it does not need that.
- Git calls are asynchronous. After anything that loads a baseline (`open`, `:DiffBase`, picking a commit) wait before checking: `h.wait(800)` is enough on a local repository.

## fzf is stubbed

The pickers run the real `fzf` binary in a terminal, which cannot complete headless. `run.sh` puts `stub/` first on the runtime path, so `require('fzf')` in a drive returns a stand-in that records every call and, when told, answers at once:

```lua
local fzf = require('fzf')
fzf.pick = 'v1'            -- the line the "user" selects, a list for several marked lines, nil means cancel
fzf.key = 'ctrl-o'         -- for pickers that take --expect, '' means <CR>
h.press('b')
fzf.last().opts.title      -- what the picker was called
fzf.last().lines           -- what it was offered
fzf.has_arg('show %-%-stat')   -- an argument matching this pattern
fzf.has('--disabled')          -- this exact argument
fzf.bind('ctrl-h')             -- the --bind argument for this key
```

The look of the real float (size, colours, italic) is not covered by any drive; check it by eye after changing `window.lua`, `pickers.lua` or `fzf.lua`.

## The loop we follow

1. Say what the next behaviour is, in one sentence, and get a yes before writing code.
2. If it is a rule about hunks, add the case to `hunks_spec.lua` first and see it fail.
3. Implement the smallest thing that makes it pass. No comments in code; names and small functions carry the meaning.
4. Add or extend a drive for the keys involved, run `run.sh`, read every line.
5. Commit with a message that says what changed for the user. Tag `diff-vN` before a change you may want to back out of.

Each file does one thing: `git.lua` runs git, `hunks.lua` computes, `window.lua` draws a float, `pickers.lua` builds fzf calls, `hunk_window.lua` and `snapshot.lua` are features, `init.lua` holds state and wires it all. A new feature should fit by adding a file or a function, not by adding a branch inside an existing one.
