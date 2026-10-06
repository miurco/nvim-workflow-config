local git = require('diff.git')
local hunks = require('diff.hunks')
local jump_to = require('diff.jump')
local window = require('diff.window')
local signs = require('diff.signs')

local base = 'HEAD'
local state = {}

local DEBOUNCE_MS = 150

local function is_file_buffer(bufnr)
	return vim.api.nvim_buf_is_valid(bufnr)
		and vim.bo[bufnr].buftype == ''
		and vim.api.nvim_buf_get_name(bufnr) ~= ''
end

local function buffer_text(bufnr)
	local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
	return table.concat(lines, '\n') .. '\n'
end

local function strip_carriage_returns(baseline, bufnr)
	if vim.bo[bufnr].fileformat == 'dos' then
		return (baseline:gsub('\r\n', '\n'))
	end
	return baseline
end

local function render(bufnr)
	local buffer = state[bufnr]
	if not buffer or not buffer.baseline or not is_file_buffer(bufnr) then return end

	buffer.signs = hunks.signs(buffer.baseline, buffer_text(bufnr))
	signs.place(bufnr, buffer.signs)
end

local function load(bufnr)
	if not is_file_buffer(bufnr) then return end
	state[bufnr] = state[bufnr] or {}

	git.baseline(vim.api.nvim_buf_get_name(bufnr), base, function(baseline)
		local buffer = state[bufnr]
		if not buffer or not is_file_buffer(bufnr) then return end

		if not baseline then
			buffer.outside_repository, buffer.signs = true, {}
			return signs.clear(bufnr)
		end

		buffer.baseline = strip_carriage_returns(baseline, bufnr)
		render(bufnr)
	end)
end

local function queue(bufnr)
	local buffer = state[bufnr]
	if not buffer then return end

	if buffer.timer then
		buffer.timer:stop()
	else
		buffer.timer = vim.uv.new_timer()
	end
	buffer.timer:start(DEBOUNCE_MS, 0, vim.schedule_wrap(function() render(bufnr) end))
end

local function forget(bufnr)
	local buffer = state[bufnr]
	if not buffer then return end

	if buffer.timer then
		buffer.timer:stop()
		buffer.timer:close()
	end
	state[bufnr] = nil
end

local function reload()
	for _, buffer in pairs(state) do
		buffer.baseline, buffer.outside_repository = nil, nil
	end
	for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
		if vim.api.nvim_buf_is_loaded(bufnr) then load(bufnr) end
	end
end

local function current_file_directory()
	local path = vim.api.nvim_buf_get_name(0)
	return path ~= '' and vim.fs.dirname(path) or vim.fn.getcwd()
end

local function jump(direction)
	if vim.wo.diff then
		return direction > 0 and ']c' or '[c'
	end

	local buffer = state[vim.api.nvim_get_current_buf()]
	local starts = hunks.starts(buffer and buffer.signs or {})
	local target = jump_to.target(starts, vim.fn.line('.'), direction)

	if not target then
		vim.notify('no changes against ' .. base)
	else
		vim.schedule(function()
			vim.api.nvim_win_set_cursor(0, { target, 0 })
			vim.cmd('normal! zvzz')
		end)
	end
	return '<Ignore>'
end

local HUNK_KEYS = '] [ next/prev   <CR> stay   q back'

local function hunk_window()
	local bufnr, source_window = vim.api.nvim_get_current_buf(), vim.api.nvim_get_current_win()
	local buffer = state[bufnr]
	local text = buffer and buffer.baseline and buffer_text(bufnr)
	local list = text and hunks.list(buffer.baseline, text) or {}
	local index = hunks.at(list, vim.fn.line('.'))
	if not index then return vim.notify('no changes against ' .. base) end

	local origin = vim.api.nvim_win_get_cursor(source_window)
	local panel

	local function title()
		return ('hunk %d of %d · %s'):format(index, #list, base)
	end

	local function place_cursor()
		vim.api.nvim_win_set_cursor(source_window, { list[index].lnum, 0 })
		vim.api.nvim_win_call(source_window, function() vim.cmd('normal! zz') end)
	end

	local function step(delta)
		index = (index - 1 + delta) % #list + 1
		place_cursor()
		panel.show(list[index].lnum, hunks.lines(list[index], buffer.baseline, text), title())
	end

	local function leave(cursor)
		panel.close()
		vim.api.nvim_win_set_cursor(source_window, cursor)
	end

	place_cursor()
	panel = window.open(source_window, list[index].lnum, hunks.lines(list[index], buffer.baseline, text), {
		title = title(),
		footer = HUNK_KEYS,
		keys = {
			[']'] = function() step(1) end,
			['['] = function() step(-1) end,
			['<CR>'] = function() leave(vim.api.nvim_win_get_cursor(source_window)) end,
			['q'] = function() leave(origin) end,
			['<Esc>'] = function() leave(origin) end,
		},
	})
end

local group = vim.api.nvim_create_augroup('diff', {})

vim.api.nvim_create_autocmd({ 'BufReadPost', 'BufWritePost' }, {
	group = group,
	callback = function(event) load(event.buf) end,
})

vim.api.nvim_create_autocmd({ 'TextChanged', 'TextChangedI' }, {
	group = group,
	callback = function(event) queue(event.buf) end,
})

vim.api.nvim_create_autocmd({ 'BufDelete', 'BufWipeout' }, {
	group = group,
	callback = function(event) forget(event.buf) end,
})

vim.api.nvim_create_autocmd('FocusGained', { group = group, callback = reload })

vim.api.nvim_create_autocmd('VimEnter', { group = group, callback = reload })

vim.api.nvim_create_user_command('DiffBase', function(opts)
	if opts.args == '' then
		return vim.notify('diff base: ' .. base)
	end

	git.resolves(opts.args, current_file_directory(), function(ok)
		if not ok then
			return vim.notify('DiffBase: unknown revision ' .. opts.args, vim.log.levels.ERROR)
		end
		base = opts.args
		reload()
	end)
end, {
	nargs = '?',
	complete = function(arglead)
		local revisions = git.revisions(current_file_directory())
		return vim.tbl_filter(function(rev) return rev:sub(1, #arglead) == arglead end, revisions)
	end,
	desc = 'Revision the change signs compare against',
})

vim.keymap.set('n', ']c', function() return jump(1) end, { expr = true, desc = 'Next change' })
vim.keymap.set('n', '[c', function() return jump(-1) end, { expr = true, desc = 'Previous change' })
vim.keymap.set('n', '<leader>hp', hunk_window, { desc = 'Hunk window' })

return { base = function() return base end }
