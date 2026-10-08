local hunks = require('diff.hunks')
local window = require('diff.window')

local KEYS = '] [ next/prev   y yank old   u revert   b base   h history   f files   p patch   <CR> stay   q back'

local M = {}

local function yank(lines)
	vim.fn.setreg('"', lines, 'l')
	if vim.o.clipboard:find('unnamedplus') then vim.fn.setreg('+', lines, 'l') end
end

function M.open(opts)
	local baseline, text, base = opts.baseline, opts.text, opts.base
	local source_window, bufnr = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
	local list = hunks.list(baseline, text)
	local index = hunks.at(list, vim.fn.line('.'))
	if not index then return false end

	local origin = vim.api.nvim_win_get_cursor(source_window)
	local panel

	local function title()
		return ('hunk %d of %d · %s'):format(index, #list, base)
	end

	local function lines()
		return hunks.lines(list[index], baseline, text)
	end

	local function place_cursor()
		vim.api.nvim_win_set_cursor(source_window, { list[index].lnum, 0 })
		vim.api.nvim_win_call(source_window, function() vim.cmd('normal! zz') end)
	end

	local function step(delta)
		index = (index - 1 + delta) % #list + 1
		place_cursor()
		panel.show(list[index].lnum, lines(), title())
	end

	local function leave(cursor)
		panel.close()
		vim.api.nvim_win_set_cursor(source_window, cursor)
	end

	local function yank_old()
		local old = hunks.base_lines(list[index], baseline)
		if #old == 0 then return vim.notify('nothing to yank, the hunk only adds') end
		yank(old)
		vim.notify(#old .. ' old line' .. (#old == 1 and '' or 's') .. ' yanked')
	end

	local function revert()
		if not vim.bo[bufnr].modifiable then return vim.notify('read-only buffer') end
		local start, finish, old = hunks.revert(list[index], baseline)
		panel.close()
		vim.api.nvim_buf_set_lines(bufnr, start, finish, false, old)
		vim.api.nvim_win_set_cursor(source_window, { math.min(start + 1, vim.api.nvim_buf_line_count(bufnr)), 0 })
	end

	place_cursor()
	panel = window.open(source_window, list[index].lnum, lines(), {
		title = title(),
		footer = KEYS,
		keys = {
			[']'] = function() step(1) end,
			['['] = function() step(-1) end,
			['y'] = yank_old,
			['u'] = revert,
			['b'] = function() panel.close(); opts.change_base() end,
			['h'] = function() panel.close(); opts.history(list[index]) end,
			['f'] = function() panel.close(); opts.files() end,
			['p'] = function() opts.patch(bufnr) end,
			['<CR>'] = function() leave(vim.api.nvim_win_get_cursor(source_window)) end,
			['q'] = function() leave(origin) end,
			['<Esc>'] = function() leave(origin) end,
		},
	})
	return true
end

return M
