local h = require('diff.spec.harness')
local file_window = require('file_window')

vim.fn.writefile({ 'x' }, 'a.txt')

local function current()
	return vim.api.nvim_get_current_win()
end

local function fixed_split()
	local window = vim.api.nvim_open_win(vim.api.nvim_create_buf(false, true), true, { split = 'left', win = -1, width = 30 })
	vim.wo[window][0].winfixbuf = true
	return window
end

local function float()
	return vim.api.nvim_open_win(vim.api.nvim_create_buf(false, true), true, { relative = 'editor', width = 10, height = 2, row = 1, col = 1 })
end

h.open('f.txt')
local first = current()
h.check('a plain window takes files: it is found where you are', file_window.find(), first)

vim.cmd.vsplit()
local second = current()
local fixed = fixed_split()
h.check('a window fixed to its buffer does not: the one you came from is found', file_window.find(), second)

vim.api.nvim_set_current_win(first)
vim.api.nvim_set_current_win(fixed)
float()
h.check('nor does a float', file_window.find() ~= nil and vim.fn.win_gettype(file_window.find()), '')
vim.cmd.close()
h.check('after a float closed over the fixed window, a file window of the tab is still found',
	vim.tbl_contains({ first, second }, file_window.find()), true)

vim.api.nvim_set_current_win(second)
vim.cmd.copen()
vim.api.nvim_set_current_win(fixed)
h.check('the quickfix window is never the answer', vim.fn.win_gettype(file_window.find()), '')
vim.cmd.cclose()

vim.api.nvim_set_current_win(fixed)
file_window.edit('a.txt')
h.check('edit opens the file in a file window and leaves the fixed one alone',
	{ vim.fn.expand('%:.'), current() ~= fixed, vim.api.nvim_win_is_valid(fixed) }, { 'a.txt', true, true })

vim.api.nvim_win_close(first, true)
vim.api.nvim_win_close(second, true)
h.check('with only the fixed window left, there is none', { #vim.api.nvim_list_wins(), file_window.find() }, { 1, nil })
file_window.edit('a.txt')
h.check('then edit makes one on the far right',
	{ vim.fn.winlayout()[2][1], vim.fn.expand('%:.'), #vim.api.nvim_list_wins() }, { { 'leaf', fixed }, 'a.txt', 2 })
h.check('and no empty buffer is left behind', #vim.fn.getbufinfo({ buflisted = 1 }), 2)

vim.api.nvim_win_close(fixed, true)
vim.cmd('bwipeout! a.txt')
vim.fn.delete('a.txt')
h.finish()
