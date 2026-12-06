# find — files, fuzzy or by regex, with the list

`<leader>p` or `:Find [text]` opens a float with a prompt and, under it, the files below the cwd that match what you typed. The right pane previews the file under the cursor.

| Key | Action |
|-----|--------|
| `<CR>` | open the file |
| `<Tab>` | mark; `<CR>` with several marked fills the quickfix list and opens the first |
| `ctrl-r` | switch between fuzzy and regex; the prompt says which, `find> ` or `regex> ` |
| `ctrl-h` | hidden files on or off, in either mode |
| `<Esc>` | close |

The header names these keys and says whether hidden files are on. A pick opens in the window you came from (`file_window`), also when the picker was started inside the fixed tree.

## Fuzzy, the default

fzf matches: the letters you type have to appear in that order, not next to each other, and the best match comes first. `abstrasin` finds `AbstractSingleServiceTest.kt`. A match in the file name outranks the same letters spread over the directories.

| You want | Type |
|----------|------|
| a few letters of the name | `abstrasin` |
| two parts, any order | `ach enums` |
| ends with | `.kt$` |
| starts with | `^payments/` |
| without | `!test` |
| exactly this text | `'Single` |

## Regex

`ctrl-r` reads the same text as a regex, in rg's dialect, the one `<leader>/` uses, matched against the path relative to the cwd. The list is redone on each keystroke, in path order.

| You want | Type |
|----------|------|
| Kotlin files | `\.kt$` |
| either of two names | `(type\|purpose)\.proto$` |
| two parts in order | `ach.*enums` |

Lower case ignores case; one upper case letter makes the match exact. A regex that does not parse yet lists nothing until it does.

`:find` could not carry a regex: the command line ends the pattern at `|`, drops the backslash of `\.` and replaces `%` with the current file name. The prompt hands the text to rg untouched.

## How it is built

`fd` lists the files, so gitignored ones are left out. Hidden ones follow the one switch in `hidden`, shared with grep and the tree. Fuzzy: fzf matches that list itself. Regex: fzf's matching is switched off, `rg` keeps the paths that match and colours the match, and fzf only draws.

With a `cwd`, fzf runs in that directory and so do `fd`, `rg` and `bat`: the list, the match and the picks are relative to it, and nothing above it can match.

| File | Purpose |
|------|---------|
| `init.lua` | the picker and its two modes, `:Find`, `<leader>p`; `run` is the same picker for another caller: `explore` reveals the pick with it, and narrows it to one directory by passing `cwd` |
| `fd.lua` | the shell lines that list every file and the ones a regex matches |
| `spec/drives/find.lua` | the drive; runs with the diff suite, `lua/diff/spec/run.sh` |

The float is `fzf.lua`, in the look of `diff/window.lua`: a shade lighter than the buffer and see-through, the text under it faint in the empty cells. The drive stubs fzf, so the switch itself and the look of the picker are checked by eye.
