local h = require('diff.spec.harness')
vim.o.clipboard = ''
require('diff')

h.open('f.txt')
local function at(lnum) vim.api.nvim_win_set_cursor(0, { lnum, 0 }) end

h.set_lines({ 'one', 'TWO!', 'THREE', 'extra', 'four' })
at(2)
h.press(' hp')
h.press('y')
h.check('y yanks the base lines linewise', { vim.fn.getreg('"', 1, true), vim.fn.getregtype('"') }, { { 'TWO', 'three' }, 'V' })
h.press('u')
h.check('u reverts an edited hunk', { h.lines(), vim.fn.line('.'), h.float() }, { 'one TWO three four', 2, nil })
vim.cmd('normal! u')
h.check('the file undo brings the edit back', h.lines(), 'one TWO! THREE extra four')

h.set_lines({ 'one', 'four' })
at(1)
h.press(' hp')
h.press('u')
h.check('u reinserts deleted lines below the gap line', { h.lines(), vim.fn.line('.') }, { 'one TWO three four', 2 })

h.set_lines({ 'one', 'TWO', 'three', 'four', 'new' })
at(5)
h.press(' hp')
h.press('y')
h.check('y on an addition has nothing to yank', h.last_message(), 'nothing to yank, the hunk only adds')
h.press('u')
h.check('u removes added lines', { h.lines(), vim.fn.line('.') }, { 'one TWO three four', 4 })

h.set_lines({ 'three', 'four' })
at(1)
h.press(' hp')
h.press('u')
h.check('u reinserts lines deleted above line 1', { h.lines(), vim.fn.line('.') }, { 'one TWO three four', 1 })

h.finish()
