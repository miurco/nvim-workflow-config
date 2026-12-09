# diff — the language

One word per thing. Code, README, spec, status line and conversation use these words and no synonyms.

## Sides

**disk**
The working copy: the file as the engineer has it. The buffer is its live view, unsaved typing included. The gutter and the hunk window follow the buffer.

**base**
The revision disk is compared against. One global default, `HEAD`; a snapshot buffer carries its own. Named `HEAD`, `staged` (the index), a branch or tag, or a commit.

**comparison**
`left ⇄ right`: left is where `+` lines come from, right is where `-` lines come from. `disk ⇄ HEAD`, `disk ⇄ 10c6c4e fix retry`, `10c6c4e fix retry ⇄ its parent`. Shown in the status line and in the hunk window title.

## Units

**commit**
Git's unit of work. Reading a commit means its delta from its parent.

**hunk**
One contiguous run of lines that differ between base and disk. Smallest unit the module shows, jumps to, yanks or reverts.

**sign**
One mark in the gutter for one buffer line: added, changed, deleted below, deleted above line 1, changed and deleted.

**gutter**
The margin left of the text where signs and line numbers live. Annotation, never content.

## Windows

**hunk window**
`<leader>hp`. Focused float on one hunk: `-` base lines, `+` disk lines, title `hunk 2 of 5 · disk ⇄ HEAD`. Keys walk hunks, yank, revert, change base, open histories, files.

**commit window**
`f`, `:DiffCommit`, or a pick in the project log. Focused float listing the files one commit touched. Keys open a file at the commit, make it the base, yank the hash.

**inline view**
`<leader>hv`. The buffer showing its own hunks in place: base lines above the disk lines that replaced them, tinted red and green, the changed part of a line stronger. On for one buffer until turned off.

**side by side**
`<leader>hd`. The base in a window right of the buffer, both in Neovim's diff mode. It follows the buffer window from file to file until closed.

**changes picker**
`<leader>hc` or `:DiffChanges`. An fzf list of the files that differ between disk and base, the diff in the preview. The files marked in it go to the quickfix list.

**snapshot buffer**
A read-only buffer holding a file as it was at a commit, named `file @ hash`, base the commit's parent. Reached with `ctrl-o` in a history picker, `<CR>` in the commit window, or `:DiffOpen`. `<Esc>` leaves it.

**history picker**
An fzf list of commits with a preview. Three scopes, same picker:
- *buffer history*, `<leader>hh`: commits that touched this file
- *line history*, visual `<leader>hh` or `h` in the hunk window: commits that touched these lines
- *project log*, `<leader>hl`: every commit

`<CR>` makes the commit the base, `ctrl-o` opens the file at the commit, `ctrl-p` toggles the preview.

**base picker**
`b` or `:DiffBase`. An fzf list of `staged`, `HEAD`, branches, remotes, tags.

## Actions

**compare** make a commit the base; disk is then read against it
**open at** show a file as it was at a commit, in a snapshot buffer
**yank old** copy a hunk's base lines to the register and clipboard
**revert** replace a hunk's disk lines with its base lines, in the buffer, undoable
**walk** move through hunks (`]` `[`) or through a commit's files (`<CR>` `<Esc>` `j`)

## Not used

*checkout*: the module never writes to the index or moves HEAD. *blame*: line history answers the better question. *preview* on its own: say which window or which picker pane.
