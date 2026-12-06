# hidden — one switch for hidden files

Whether hidden files are shown is one setting, shared by the tree, find and grep. What the tree shows is what find lists and what grep searches; there is no second setting to keep in step.

| Where | Key | Where it says so |
|-------|-----|------------------|
| the tree | `h` | the title ends in `· hidden on` |
| the find picker | `ctrl-h` | the header, `ctrl-h: hidden [on]` |
| the grep picker | `ctrl-h` | the footer, `ctrl-h: hidden [on]` |

Flip it in one place and the other two follow. A tree that is on screen redraws when another tree flips the switch, when a picker that flipped it ends, or when the editor regains the focus.

## What hidden means

A name that starts with a dot: `.env`, `.github/`. `.git` is never shown or searched. Gitignored files stay out either way; that is a different question and this switch does not answer it.

Off until you turn it on. It is kept across sessions and shared by every running Neovim.

Searching under a hidden directory needs nothing special: `f` or `s` on `.github/` in the tree runs inside it, and what lies below is not hidden from there.

## How it is built

The switch is the file `hidden` in Neovim's state directory: empty or absent is off. A picker is a shell process, so it reads and flips the file with a shell line; the editor does the same from Lua.

| Name | Purpose |
|------|---------|
| `fd_sh`, `rg_sh` | shell text that becomes the tool's flags when the switch is on, put inside the command a picker runs |
| `status_sh` | shell line that prints `on` or `off` |
| `toggle_sh` | shell line that flips the switch |
| `shown()`, `toggle()` | the same two, from Lua; `toggle()` announces itself as the `User` event `HiddenToggled`, named by `TOGGLED` |
| `fd_flags()` | fd's flags as a list, for a call made from Lua |

| File | Purpose |
|------|---------|
| `init.lua` | all of the above |
| `spec/drives/hidden.lua` | the drive: both sides flip it, both tools obey it; runs with the diff suite, `lua/diff/spec/run.sh` |

It requires none of the other modules.
