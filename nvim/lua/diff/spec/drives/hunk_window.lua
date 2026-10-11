local h = require('diff.spec.harness')
require('diff')

h.open('f.txt')
h.set_lines({ 'one', 'two!', 'three', 'four', 'five' })
local source = vim.api.nvim_get_current_win()
local function cursor() return vim.api.nvim_win_get_cursor(source)[1] end

vim.api.nvim_win_set_cursor(source, { 3, 0 })
h.press(' hp')
h.check('opens on the next hunk when the cursor is off one', { h.float_title(), h.float_lines(), cursor() }, { 'hunk 2 of 2 · disk ⇄ HEAD', { '+five' }, 5 })
h.press(']')
h.check('] wraps to the first hunk and moves the file cursor', { h.float_title(), h.float_lines(), cursor() }, { 'hunk 1 of 2 · disk ⇄ HEAD', { '-TWO', '+two!' }, 2 })
h.press('[')
h.check('[ wraps back to the last hunk', { h.float_title(), cursor() }, { 'hunk 2 of 2 · disk ⇄ HEAD', 5 })
h.press('<CR>')
h.check('<CR> closes and stays on the hunk', { h.float(), cursor() }, { nil, 5 })

vim.api.nvim_win_set_cursor(source, { 1, 0 })
h.press(' hp')
h.press(']')
h.press('q')
h.check('q closes and returns to where it was opened', { h.float(), cursor() }, { nil, 1 })

h.set_lines({ 'one', 'TWO', 'three', 'four' })
h.press(' hp')
h.check('no hunks is reported', { h.float(), h.last_message() }, { nil, 'no changes, disk ⇄ HEAD' })

h.finish()
