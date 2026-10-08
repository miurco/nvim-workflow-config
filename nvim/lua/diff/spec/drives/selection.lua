local h = require('diff.spec.harness')
require('diff')
local fzf = require('fzf')

h.open('f.txt')
vim.api.nvim_buf_set_lines(0, 0, 0, false, { 'new', 'newer' })
h.wait(300)

vim.api.nvim_win_set_cursor(0, { 1, 0 })
h.press('Vj hh')
h.check('new lines have no history', { h.last_message(), vim.fn.mode() }, { 'no history, these lines are new', 'n' })

vim.api.nvim_win_set_cursor(0, { 4, 0 })
h.press('V hh')
h.wait(1000)
h.check('a selection below unsaved lines maps to its base lines', { fzf.last().opts.title, fzf.has_arg('log %-L2,2:'), fzf.has_arg('awk') }, { 'history of lines 2-2 · HEAD', true, true })

h.finish()
