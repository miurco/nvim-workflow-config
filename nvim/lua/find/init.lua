local fd = require('find.fd')
local file_window = require('file_window')
local fzf = require('fzf')
local hidden = require('hidden')
local STYLE = require('diff.window').STYLE
local shortcuts = require('shortcuts')

local FUZZY, REGEX = 'find> ', 'regex> '
local KEYS = 'enter: open   tab: mark   ctrl-r: fuzzy / regex   ctrl-h: hidden'
shortcuts.window('find', 'picker', KEYS)

local M = {}

local function open_all(files)
	if #files == 1 then return file_window.edit(files[1]) end
	local items = vim.tbl_map(function(file) return { filename = file, lnum = 1 } end, files)
	vim.fn.setqflist({}, ' ', { title = 'Find', items = items })
	file_window.enter()
	vim.cmd('copen | cfirst')
end

local function switching(prompt, search, change, listing)
	return search .. '+' .. change .. '(change)+change-prompt(' .. prompt .. ')+reload:' .. listing
end

local function by_mode(in_fuzzy, in_regex)
	return 'if [ "$FZF_PROMPT" = "' .. FUZZY .. '" ]; then printf %s ' .. vim.fn.shellescape(in_fuzzy)
		.. '; else printf %s ' .. vim.fn.shellescape(in_regex) .. '; fi'
end

local matching = fd.matching:gsub('{q}', '\\{q}')
local switch = by_mode(switching(REGEX, 'disable-search', 'rebind', matching), switching(FUZZY, 'enable-search', 'unbind', fd.every))
local relist = by_mode('reload:' .. fd.every, 'reload:' .. matching)
local header = 'transform-header#echo "' .. KEYS .. ' [$(' .. hidden.status_sh .. ')]"#'
local toggle_hidden = 'execute-silent#' .. hidden.toggle_sh .. '#'

function M.run(opts, on_select)
	fzf.run({
		'--ansi',
		'--scheme=path',
		'--multi',
		'--layout=reverse',
		'--with-shell=sh -c',
		'--prompt=' .. FUZZY,
		'--query=' .. (opts.query or ''),
		'--preview=bat --style=numbers --color=always -- {}',
		'--preview-window=right,55%',
		'--bind=change:reload:' .. fd.matching,
		'--bind=start:unbind(change)+' .. header .. '+reload:' .. fd.every,
		'--bind=ctrl-r:transform:' .. switch,
		'--bind=ctrl-h:' .. toggle_hidden .. '+' .. header .. '+transform:' .. relist,
	}, on_select, nil, vim.tbl_extend('force', STYLE, { title = opts.title, cwd = opts.cwd }))
end

function M.open(query)
	M.run({ title = 'find ' .. vim.fn.fnamemodify(vim.fn.getcwd(), ':~'), query = query }, open_all)
end

vim.api.nvim_create_user_command('Find', function(command) M.open(command.args) end, { nargs = '?', desc = 'Find files' })
vim.keymap.set('n', '<leader>p', function() M.open() end, { desc = 'Find files' })
shortcuts.entry('find', '<leader>p', 'find files')

return M
