local h = require('diff.spec.harness')
require('config.keymaps')

vim.fn.writefile({ 'one', 'two' }, 'a.txt')
vim.fn.writefile({ 'one' }, 'b.txt')

local function at()
	return vim.fn.expand('%:.') .. ':' .. vim.fn.line('.')
end

vim.fn.setqflist({}, ' ', { items = {
	{ filename = 'a.txt', lnum = 1 },
	{ filename = 'a.txt', lnum = 2 },
	{ filename = 'b.txt', lnum = 1 },
} })
vim.cmd('cfirst')

h.press('<C-n>')
h.check('<C-n> steps to the next entry', at(), 'a.txt:2')
h.press('<C-n>')
h.press('<C-n>')
h.check('<C-n> after the last entry starts over at the first', at(), 'a.txt:1')
h.press('<C-p>')
h.check('<C-p> before the first entry goes to the last', at(), 'b.txt:1')
h.press('<C-p>')
h.check('<C-p> steps to the previous entry', at(), 'a.txt:2')

vim.cmd('copen')
h.press('<C-n>')
h.check('from inside the list it steps too, and lands in the file', at(), 'b.txt:1')
vim.cmd('cclose')

vim.fn.setqflist({}, 'f')
h.press('<C-n>')
h.check('with no list it says so and raises nothing', h.last_message(), 'nothing in the quickfix list')

vim.cmd.edit('a.txt')
vim.api.nvim_win_set_cursor(0, { 1, 0 })
h.press('>>')
h.check('>> is the indent of Vim again', vim.api.nvim_get_current_line():match('^%s+one$') ~= nil, true)
h.press('<<')
h.check('<< is the dedent of Vim again', vim.api.nvim_get_current_line(), 'one')

vim.cmd('bwipeout!')
vim.fn.delete('a.txt')
vim.fn.delete('b.txt')
h.finish()
