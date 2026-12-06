# shortcuts — every key, by capability

`<leader>?` or `:Shortcuts` opens a page that lists the registered shortcuts, one group per capability. `q` or `<Esc>` closes it.

It defines no key for anyone else. A shortcut is still set the plain way, with `vim.keymap.set` or a window's own keys; one more line tells the registry about it, and the page reads the registry when it is shown.

## The model

| Word | Meaning |
|------|---------|
| capability | a thing the editor can do for you: git, find, grep, explore. One group on the page |
| entry | a global key of a capability, pressed from anywhere: `<leader>p` opens find, `]c` jumps to the next change |
| window keys | the keys that only work inside one of the capability's windows, `u` in the hunk window, `f` in the tree |

Every shortcut belongs to one capability. The page is grouped by capability, never split into global and local.

## Registering

An entry, next to the key it describes:

```lua
vim.keymap.set('n', '<leader>p', function() M.open() end, { desc = 'Find files' })
shortcuts.entry('find', '<leader>p', 'find files')
```

A window, with the line it already shows in its footer:

```lua
local KEYS = '<CR> open file   b base   y hash   q close'
shortcuts.window('git', 'commit window', KEYS)
```

- The line sits next to the definition, so the two are changed together.
- A window registers its footer line as it is, three spaces between shortcuts. The page and the window then say the same words. A picker does the same with the line in its header or footer; a window that shows no line registers one in the same form, next to its keys.
- Registering the same key or the same window again replaces it.
- What is not registered is not on the page; nothing is scanned or guessed.
- The line runs when its module loads, so a capability has to be loaded at startup to be listed. That is why `init.lua` requires `explore`.

## The page

Capabilities in alphabetical order. In each, the `entry` row first, then one row per window, alphabetical. A row that does not fit continues under its own shortcuts; a shortcut is never cut. The page is at most 110 columns wide and scrolls when it is taller than the screen.

Its background and border are `ShortcutsWindow` and `ShortcutsBorder`. They default to `NormalFloat` and `FloatBorder`; `config/highlights.lua` links them to the diff window's, so the page reads as the same layer.

## Layout

| File | Purpose |
|------|---------|
| `init.lua` | the registry, `entry` and `window`; the page's window; `:Shortcuts`, `<leader>?` |
| `page.lua` | groups to lines at a width, with what to highlight, pure |
| `spec/drives/shortcuts.lua` | the drive; runs with the diff suite, `lua/diff/spec/run.sh` |

It requires none of the other modules and no plugin. The only link is the line the others call.

## Deliberately absent

A way to define keys, a popup while you type a prefix, and commands: the page is for keys. The keys defined under `config/`, the LSP keys among them, are not registered yet, except the two that open the tree and the pair that steps through the quickfix list.
