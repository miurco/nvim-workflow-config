local h = require('diff.spec.harness')
local fzf = require('fzf')
local lines = require('buffers.lines')
local STYLE = require('diff.window').STYLE
require('buffers')

local KEYS = 'enter: open   ctrl-v: vertical   ctrl-x: horizontal'
local NAMES = { 'open/one.txt', 'open/two.txt', 'open/three.txt' }

vim.fn.mkdir('open', 'p')
for _, name in ipairs(NAMES) do vim.fn.writefile({ 'a', 'b', 'c' }, name) end

local function path(name)
	return vim.fn.getcwd() .. '/' .. name
end

local function shown(line)
	return vim.split(line, '\t', { plain = true })[4]
end

local function line_of(name)
	return vim.iter(fzf.last().lines):find(function(line) return shown(line) == name end)
end

local function pick(name, key)
	fzf.pick = nil
	vim.cmd.Buffers()
	fzf.pick, fzf.key = line_of(name), key or ''
	vim.cmd.Buffers()
end

local function buffers_in_windows()
	return vim.tbl_map(function(window) return vim.fn.bufname(vim.api.nvim_win_get_buf(window)) end, vim.api.nvim_tabpage_list_wins(0))
end

h.check('most recently used first, the buffer you are in last, unsaved ones marked',
	lines.of({
		{ bufnr = 1, name = path('open/one.txt'), lnum = 3, changed = 0, lastused = 10 },
		{ bufnr = 2, name = path('open/two.txt'), lnum = 7, changed = 1, lastused = 30 },
		{ bufnr = 3, name = '', lnum = 1, changed = 0, lastused = 20 },
	}, 2),
	{
		'3\t1\t\t[No Name]',
		'1\t3\t' .. path('open/one.txt') .. '\topen/one.txt',
		'2\t7\t' .. path('open/two.txt') .. '\topen/two.txt [+]',
	})
h.check('used in the same second: the newer buffer first',
	vim.tbl_map(shown, lines.of({
		{ bufnr = 4, name = path('open/one.txt'), lnum = 1, changed = 0, lastused = 5 },
		{ bufnr = 6, name = path('open/two.txt'), lnum = 1, changed = 0, lastused = 5 },
	}, 9)),
	{ 'open/two.txt', 'open/one.txt' })

for _, name in ipairs(NAMES) do vim.cmd.edit(name) end

fzf.pick = nil
h.press(' b')
h.check('<leader>b lists the open buffers, the one you are in last',
	{ fzf.last().opts.title, vim.tbl_map(shown, fzf.last().lines) },
	{ 'buffers', { 'open/two.txt', 'open/one.txt', 'open/three.txt' } })
h.check('the footer shows the line the shortcuts page lists',
	{ fzf.has('--footer=' .. KEYS), h.shortcuts('buffers', 'picker'), h.shortcuts('buffers', 'entry') },
	{ true, KEYS, '<leader>b pick an open buffer' })
h.check('only the name is matched and shown; the preview is the file at the line you left it on',
	{ fzf.has('--with-nth=4'), fzf.has_arg('^%-%-preview=bat .*%-%-highlight%-line {2} %-%- {3}') }, { true, true })
h.check('the float is a see-through layer, like the diff window',
	{ fzf.last().opts.winblend, fzf.last().opts.winhighlight }, { STYLE.winblend, STYLE.winhighlight })

pick('open/one.txt')
h.check('enter shows the buffer in the window you are in', buffers_in_windows(), { 'open/one.txt' })

pick('open/two.txt', 'ctrl-v')
h.check('ctrl-v shows it in a vertical split and puts you there',
	{ vim.fn.winlayout()[1], vim.fn.sort(buffers_in_windows()), vim.fn.expand('%:.') },
	{ 'row', { 'open/one.txt', 'open/two.txt' }, 'open/two.txt' })
vim.cmd.only()

pick('open/three.txt', 'ctrl-x')
h.check('ctrl-x shows it in a horizontal split and puts you there',
	{ vim.fn.winlayout()[1], vim.fn.sort(buffers_in_windows()), vim.fn.expand('%:.') },
	{ 'col', { 'open/three.txt', 'open/two.txt' }, 'open/three.txt' })
vim.cmd.only()

fzf.pick, fzf.key = {}, 'ctrl-v'
vim.cmd.Buffers()
h.check('a split key with nothing under the cursor does nothing', buffers_in_windows(), { 'open/three.txt' })

local file_window = vim.api.nvim_get_current_win()
local fixed = vim.api.nvim_open_win(vim.api.nvim_create_buf(false, true), true, { split = 'left', win = -1, width = 30 })
vim.wo[fixed][0].winfixbuf = true
pick('open/one.txt')
h.check('started inside a window fixed to its buffer, the pick shows in the file window',
	{ vim.api.nvim_get_current_win(), vim.fn.expand('%:.'), vim.api.nvim_win_is_valid(fixed) }, { file_window, 'open/one.txt', true })

vim.api.nvim_win_close(fixed, true)
vim.fn.delete('open', 'rf')
h.finish()
