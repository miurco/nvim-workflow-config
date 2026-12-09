# diff — change signs in the gutter

Shows where you changed each buffer, and lets you pick what "changed" is measured against. No plugin; `vim.text.diff`, `vim.system` and extmarks do the work.

Loaded from `nvim/init.lua` with `require('diff')`. The words used here are defined in `LANGUAGE.md`; how it is developed and checked is in `spec/README.md`.

## Signs

Signs appear on their own as soon as a file opens. They are computed from the buffer, not from the file on disk, so they follow what you type and do not wait for a write.

| Glyph | Group | Meaning |
|-------|-------|---------|
| `│` | `Added` | line is new |
| `│` | `Changed` | line was edited |
| `_` | `Removed` | lines were deleted below this one |
| `‾` | `Removed` | lines were deleted above line 1 |
| `~` | `Changed` | line was edited and lines after it were deleted |

Add and change share the glyph and differ only in colour, so the column stays readable. Colours come from your colourscheme's standard `Added`, `Changed` and `Removed` groups. To override, set `DiffSignAdd`, `DiffSignChange` or `DiffSignDelete` in `config/highlights.lua`. The hunk window's background and border are `DiffWindow` and `DiffWindowBorder`, set in the same place.

## Keys and commands

| Command | Action |
|---------|--------|
| `:DiffBase` | print the current base |
| `:DiffBase <rev>` | compare every buffer against `<rev>` |
| `:DiffBase index` | compare against the index, showing unstaged work only |
| `:DiffHistory` | fzf list of the commits that touched this file; picking one makes it the base and opens the hunk window |
| `:DiffOpen <rev>` | open this file as it was at `<rev>`, read-only, compared against `<rev>^` |
| `:DiffCommit <rev>` | the commit window: every file `<rev>` touched |
| `:DiffLog` | fzf list of every commit in the repository; picking one opens its commit window |
| `:DiffChanges` | fzf list of the files that differ from the base, same as `<leader>hc` |
| `:DiffInline` | the inline view on or off for this buffer, same as `<leader>hv` |

| Key | Action |
|-----|--------|
| `]c` | next change |
| `[c` | previous change |
| `<leader>hp` | open the hunk window |
| `<leader>hv` | inline view: every change shown in the buffer itself; again to turn it off |
| `<leader>hd` | side by side: the base in a window beside the buffer; again to close |
| `<leader>hc` | the changes picker: every file that differs from the base |
| `<leader>hh` | file history, same as `:DiffHistory` |
| `<leader>hh` (visual) | commits that touched the selected lines, mapped through the hunks to their base line numbers |
| `<leader>hl` | project log, same as `:DiffLog` |

`<Tab>` after `:DiffBase ` completes `index`, `HEAD`, then your branches, remotes and tags, newest first. `]c` and `[c` stop once per hunk, wrap around the file, and fall through to Vim's own meaning inside a real `:diffsplit`.

`<leader>hp` opens a focused float on the hunk under the cursor, or the next one after it, with its base lines as `-` and its buffer lines as `+`. Inside it:

| Key | Action |
|-----|--------|
| `]` / `[` | next / previous hunk, the cursor in the file follows |
| `y` | yank the base version of the hunk, linewise |
| `u` | put the base version back in the buffer; the file's own `u` undoes it |
| `b` | pick another base from an fzf list of revisions; the window reopens against it |
| `h` | fzf list of the commits that touched the hunk's lines (`git log -L`); picking one makes it the base |
| `f` | the commit window for the base commit |
| `<CR>` | close, stay on the hunk |
| `q` / `<Esc>` | close, go back to where you opened it |

The window snapshots the buffer when it opens; the keys read from that snapshot.

## Inline view

`<leader>hv` turns the buffer you are in into a reading of its own diff, all of it at once, where the hunk window shows one hunk at a time:

- a line that is new or edited is tinted green
- the base lines it replaced, or that were deleted, are shown in place just above it, tinted red; they are not part of the text, the cursor skips them and nothing is written
- on an edited line the part that changed is tinted stronger, on both the old and the new line

The buffer stays the buffer: you keep editing, the view follows what you type, a new base redraws it, and `]c` / `[c` walk the changes as before. It is on for the buffer you asked in, until `<leader>hv` again.

The tints are the ones the changes picker's preview uses, kept in `tints.lua`. To change them set `DiffInlineAdded`, `DiffInlineAddedPart`, `DiffInlineRemoved` or `DiffInlineRemovedPart` in `config/highlights.lua`. The removed lines carry no syntax colours.

## Side by side

`<leader>hd` puts the base in a window right of the buffer, both in Neovim's own diff mode: changed lines are highlighted on both sides, the changed characters inside them stand out, unchanged stretches fold away, and the two windows scroll together. The buffer is left, the base right, the order the status line reads: `disk ⇄ HEAD`. You stay in the buffer and can keep typing; the comparison follows.

| Key | Action |
|-----|--------|
| `]c` / `[c` | next / previous change, Vim's own |
| `do` | in the buffer: put the base lines back for the change under the cursor |
| `zR` / `zM` | open every fold / close them again, Vim's own |
| `<leader>hd` | close, from either window |
| `q` | close, in the base window |

The base window names what it holds and these keys in its top line. It cannot be edited and no file opens in it.

While it is open it follows the buffer window: open another file there, by any means, and the base window shows that file's base. A new base (`:DiffBase`, a commit made elsewhere) shows in it at once. Closing it, or closing the buffer window, leaves diff mode everywhere in the tab page, also in a buffer that left the window earlier.

## Changes

`<leader>hc` or `:DiffChanges` lists every file that differs between disk and the base, in an fzf float: against `HEAD` that is all local work, staged or not. Files git does not know yet are listed too. It opens only when asked for, never by itself.

| Mark | Meaning |
|------|---------|
| `M` | modified |
| `A` | added |
| `D` | deleted |
| `R` | renamed |
| `?` | not known to git yet |

The right pane is the diff of the file under the cursor against the base, drawn by `delta`: the code keeps its syntax colours on both removed and added lines, which are tinted in a soft red and green, and each line carries its number on both sides. The frame is the colour of the float's border. These colours are in `delta.lua`. For a `?` file it is the file itself.

| Key | Action |
|-----|--------|
| `tab` | mark the file, and move to the next |
| `<CR>` | send the marked files to the quickfix list, or the one under the cursor when none is marked |
| `ctrl-d` / `ctrl-u` | scroll the diff |
| `<Esc>` | close |

Moving through the list shows each file's diff. `<CR>` fills the quickfix list, named after the comparison, opens it and shows its first file; `<C-n>` and `<C-p>` then walk the files. Each entry says what happened to the file. A deleted file is left out, since there is nothing on disk to open. It follows the base: after `:DiffBase main` it is everything this branch changed, after `:DiffBase index` only what is not staged yet.

## The base

Defaults to `HEAD`, so out of the box the gutter answers *what have I changed since the last commit on this branch*.

| You want | Base |
|----------|------|
| uncommitted work | `HEAD` (default) |
| everything on this feature | `master`, `main`, `origin/main` |
| only what is not staged yet | `index` |
| since three commits back | `HEAD~3` |
| against a release | any tag or SHA |

The status line names both sides of the comparison, left is where `+` lines come from, right is where `-` lines come from:

| Shows | Meaning |
|-------|---------|
| `disk ⇄ HEAD` | your file against the last commit, the default |
| `disk ⇄ staged` | against the index |
| `disk ⇄ main` | against a branch or tag |
| `disk ⇄ 10c6c4e fix retry · 6 hours ago` | against a commit you picked |
| `10c6c4e fix retry ⇄ its parent` | a snapshot buffer: what the commit did |

It is highlighted whenever the base is not `HEAD`, absent outside a repository (`lua/statusline.lua`). The hunk window title carries the same words.

In every history picker the right pane previews the commit under the cursor; `ctrl-p` toggles it between the stat and the commit's patch to the file (for a line history, between the tracked lines and the whole file). `<CR>` makes the commit the base, `ctrl-o` opens the file as it was at that commit instead: a read-only buffer named `file @ hash` whose base is the commit's parent, so its gutter and hunk window show exactly what that commit did to the file. `y` lifts old text out of it, `h` walks further back, `<Esc>` or `q` brings the original buffer back. Nothing is written to disk or to git.

## The commit window

Answers *what delta does this commit introduce*. One line per file the commit touched, with its status (`A` added, `M` modified, `D` deleted, `R` renamed). Reached with `f` from the hunk window (the base commit), `f` from a snapshot buffer (its commit), `:DiffCommit <rev>`, or by picking a commit in `:DiffLog`.

| Key | Action |
|-----|--------|
| `<CR>` | open the file under the cursor as it was at the commit, against its parent; `<Esc>` there comes back here |
| `b` | make the commit the base for your buffer |
| `y` | yank the hash |
| `q` / `<Esc>` | close |

Walking a commit is `<CR>`, read, `<Esc>`, `j`, `<CR>`.

The base is global: one setting for all buffers, except that a snapshot buffer carries its own, shown in the status line. It is resolved in the repository of the file you are looking at, not in Neovim's working directory, so a branch name works even when those differ. An unresolvable name is reported and the current base is kept.

A file the base revision never knew, including an untracked one, has an empty baseline and so reads as entirely added. A file outside any repository gets no signs and no errors.

## Refresh

| Trigger | Effect |
|---------|--------|
| typing | re-diff, 150 ms after the last keystroke |
| `:w` | re-read the baseline, then re-diff |
| window regains focus, `:!` finishes, a terminal job exits | re-read every baseline, for git used elsewhere |
| `:DiffBase` | re-read every baseline, then re-diff |

## Layout

| File | Purpose |
|------|---------|
| `init.lua` | state, the base per buffer, autocommands, commands and keys |
| `git.lua` | the baseline via `git show <base>:<file>`, histories and commits via `git log` / `git show`, the changed files via `git diff --name-status`, async |
| `hunks.lua` | baseline vs buffer to a hunk list, and the signs, starts, `-`/`+` lines and inline view of it, pure |
| `signs.lua` | extmarks in the gutter |
| `highlights.lua` | default highlight links that survive a colourscheme change |
| `snapshot.lua` | a read-only buffer holding a file at a revision |
| `pickers.lua` | the fzf lists for revisions, commits and changed files, and their preview commands |
| `quickfix.lua` | the changed files picked in the changes picker, as a quickfix list |
| `delta.lua` | the `delta` command line for a preview pane: its colours, soft on a dark float |
| `inline.lua` | the inline view: base lines as virtual lines, tints on disk lines |
| `tints.lua` | the red and green behind removed and added lines, shared by the inline view and the preview |
| `side_by_side.lua` | the base in a window beside the buffer, in Neovim's diff mode; knows nothing about git |
| `register.lua` | one yank that also fills the system clipboard when `'clipboard'` says so |
| `jump.lua` | where `]c` and `[c` land, pure |
| `hunk_window.lua` | the hunk window: which hunk is shown and what its keys do |
| `commit_window.lua` | the commit window: the files of one commit and what its keys do |
| `window.lua` | a focused float with a title, a footer and its own keys; knows nothing about hunks |
| `spec/` | pure cases and headless drives; `lua/diff/spec/run.sh` from `nvim/`, see `spec/README.md` |

`hunks.lua` and `jump.lua` hold the logic worth testing and touch nothing outside themselves, which is why they are separate files. Both are callable from a headless Neovim without a buffer or a repository. `init.lua` keeps one hunk list per buffer; signs and jumps are derived from it, and the hunk window diffs afresh when it opens so it never shows a stale list.

## Deliberately absent

Staging, resetting and blame. The module answers *where did I change this, and from what* and nothing else; `lazygit` covers the rest.

## Requires

Neovim with `vim.text.diff`, `vim.system` and `vim.uv`, plus `git` on `PATH`; the pickers need `fzf`, and the changes picker `delta` and `bat` for its preview. Its windows register their keys with `shortcuts`, and the quickfix list opens its first file in the window `file_window` names. Built against 0.13 nightly.
