local file_window = require('file_window')
local fzf = require('fzf')
local lines = require('buffers.lines')
local shortcuts = require('shortcuts')
local STYLE = require('diff.window').STYLE

local KEYS = 'enter: open   ctrl-v: vertical   ctrl-x: horizontal'
local SPLIT = { ['ctrl-v'] = vim.cmd.vsplit, ['ctrl-x'] = vim.cmd.split }
shortcuts.window('buffers', 'picker', KEYS)

local function show(picked)
	local key, line = picked[1], picked[2]
	if not line then return end
	file_window.enter()
	if SPLIT[key] then SPLIT[key]() end
	vim.cmd.buffer(line:match('^%d+'))
end

local function open()
	fzf.run({
		'--scheme=path',
		'--layout=reverse',
		'--with-shell=sh -c',
		'--prompt=buffers> ',
		'--delimiter=\t',
		'--with-nth=4',
		'--expect=ctrl-v,ctrl-x',
		'--footer=' .. KEYS,
		'--preview=bat --style=numbers --color=always --highlight-line {2} -- {3} 2>/dev/null',
		'--preview-window=right,55%,+{2}/2',
	}, show, lines.of(vim.fn.getbufinfo({ buflisted = 1 }), vim.api.nvim_get_current_buf()), vim.tbl_extend('force', STYLE, { title = 'buffers' }))
end

vim.api.nvim_create_user_command('Buffers', open, { desc = 'Pick an open buffer' })
vim.keymap.set('n', '<leader>b', open, { desc = 'Pick an open buffer' })
shortcuts.entry('buffers', '<leader>b', 'pick an open buffer')

return { open = open }
