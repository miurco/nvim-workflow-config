local hunks = require('diff.hunks')
local window = require('diff.window')

local KEYS = '] [ next/prev   <CR> stay   q back'

local M = {}

function M.open(baseline, text, base)
	local source_window = vim.api.nvim_get_current_win()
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

	place_cursor()
	panel = window.open(source_window, list[index].lnum, lines(), {
		title = title(),
		footer = KEYS,
		keys = {
			[']'] = function() step(1) end,
			['['] = function() step(-1) end,
			['<CR>'] = function() leave(vim.api.nvim_win_get_cursor(source_window)) end,
			['q'] = function() leave(origin) end,
			['<Esc>'] = function() leave(origin) end,
		},
	})
	return true
end

return M
