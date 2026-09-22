-- Live grep with preview. :Grep [query], <leader>/ (normal: empty, visual: selection)
--
--   fzf.lua        float + fzf process, returns the selected lines
--   grep/rg.lua    rg command, its toggled flags, regex escaping

local fzf = require('fzf')
local rg = require('grep.rg')

-- fzf actions, composed with '+' in the binds below
local reload = 'reload:' .. rg.search
local toggle_hidden = 'execute-silent#' .. rg.toggle_hidden .. '#'
local footer = 'transform-footer#echo "ctrl-h: hidden [$(' .. rg.hidden_status .. ')] | tab: mark | enter: open / quickfix"#'

-- rg line "file:lnum:col:text" -> quickfix item
local function parse(line)
	local file, lnum, col, text = line:match('^(.-):(%d+):(%d+):(.*)$')
	return { filename = file, lnum = tonumber(lnum), col = tonumber(col), text = text }
end

local function jump(item)
	vim.cmd.edit(vim.fn.fnameescape(item.filename))
	vim.api.nvim_win_set_cursor(0, { item.lnum, item.col - 1 })
	vim.cmd('normal! zvzz')
end

local function accept(lines)
	local items = vim.tbl_map(parse, lines)
	if #items == 1 then return jump(items[1]) end
	vim.fn.setqflist({}, ' ', { title = 'Grep', items = items })
	vim.cmd('copen | cfirst')
end

local function open(query)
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
	}, accept)
end

local function open_selection()
	local region = vim.fn.getregion(vim.fn.getpos('v'), vim.fn.getpos('.'), { type = vim.fn.mode() })
	open(rg.literal(vim.trim(region[1])))
end

vim.api.nvim_create_user_command('Grep', function(opts) open(opts.args) end, { nargs = '?', desc = 'Live grep' })
vim.keymap.set('n', '<leader>/', open, { desc = 'Live grep' })
vim.keymap.set('x', '<leader>/', open_selection, { desc = 'Live grep selection' })

return { open = open }
