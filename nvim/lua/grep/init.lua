local file_window = require('file_window')
local fzf = require('fzf')
local hidden = require('hidden')
local rg = require('grep.rg')
local shortcuts = require('shortcuts')
local STYLE = require('diff.window').STYLE

local KEYS = 'enter: open / quickfix   tab: mark   ctrl-h: hidden'
shortcuts.window('grep', 'picker', KEYS)

local reload = 'reload:' .. rg.search
local toggle_hidden = 'execute-silent#' .. hidden.toggle_sh .. '#'
local footer = 'transform-footer#echo "' .. KEYS .. ' [$(' .. hidden.status_sh .. ')]"#'

local function match_in(directory, line)
	local file, lnum, col, text = line:match('^(.-):(%d+):(%d+):(.*)$')
	return { filename = vim.fs.joinpath(directory, file), lnum = tonumber(lnum), col = tonumber(col), text = text }
end

local function jump(match)
	file_window.edit(match.filename)
	vim.api.nvim_win_set_cursor(0, { match.lnum, match.col - 1 })
	vim.cmd('normal! zvzz')
end

local function accept(matches)
	if #matches == 1 then return jump(matches[1]) end
	vim.fn.setqflist({}, ' ', { title = 'Grep', items = matches })
	file_window.enter()
	vim.cmd('copen | cfirst')
end

local function open(query, directory)
	directory = directory or vim.fn.getcwd()
	fzf.run({
		'--ansi',
		'--disabled',
		'--multi',
		'--layout=reverse',
		'--with-shell=sh -c',
		'--prompt=grep> ',
		'--query=' .. (query or ''),
		'--delimiter=:',
		'--preview=bat --style=numbers --color=always --highlight-line {2} -- {1}',
		'--preview-window=right,55%,+{2}/2',
		'--bind=start:' .. footer .. '+' .. reload,
		'--bind=change:' .. reload,
		'--bind=ctrl-h:' .. toggle_hidden .. '+' .. footer .. '+' .. reload,
	}, function(lines)
		accept(vim.tbl_map(function(line) return match_in(directory, line) end, lines))
	end, nil, vim.tbl_extend('force', STYLE, { title = 'grep ' .. vim.fn.fnamemodify(directory, ':~'), cwd = directory }))
end

local function open_selection()
	local region = vim.fn.getregion(vim.fn.getpos('v'), vim.fn.getpos('.'), { type = vim.fn.mode() })
	open(rg.literal(vim.trim(region[1])))
end

vim.api.nvim_create_user_command('Grep', function(opts) open(opts.args) end, { nargs = '?', desc = 'Live grep' })
vim.keymap.set('n', '<leader>/', function() open() end, { desc = 'Live grep' })
vim.keymap.set('x', '<leader>/', open_selection, { desc = 'Live grep selection' })
shortcuts.entry('grep', '<leader>/', 'live grep, or grep the selection')

return { open = open }
