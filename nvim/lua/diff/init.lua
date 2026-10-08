local fzf = require('fzf')
local git = require('diff.git')
local hunks = require('diff.hunks')
local jump_to = require('diff.jump')
local hunk_window = require('diff.hunk_window')
local signs = require('diff.signs')
local snapshot = require('diff.snapshot')

local base = 'HEAD'
local state = {}

local DEBOUNCE_MS = 150

local function snapshot_of(bufnr)
	return vim.b[bufnr].diff_snapshot
end

local function is_file_buffer(bufnr)
	if not vim.api.nvim_buf_is_valid(bufnr) then return false end
	if snapshot_of(bufnr) then return true end
	return vim.bo[bufnr].buftype == '' and vim.api.nvim_buf_get_name(bufnr) ~= ''
end

local function path_of(bufnr)
	local snapshot = snapshot_of(bufnr)
	return snapshot and snapshot.path or vim.api.nvim_buf_get_name(bufnr)
end

local function base_of(bufnr)
	local snapshot = snapshot_of(bufnr)
	return snapshot and snapshot.base or base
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

	buffer.hunks = hunks.list(buffer.baseline, buffer_text(bufnr))
	signs.place(bufnr, hunks.signs(buffer.hunks))
end

local function load(bufnr, on_done)
	if not is_file_buffer(bufnr) then return end
	state[bufnr] = state[bufnr] or {}

	git.baseline(path_of(bufnr), base_of(bufnr), function(baseline)
		local buffer = state[bufnr]
		if not buffer or not is_file_buffer(bufnr) then return end

		if not baseline then
			buffer.outside_repository, buffer.hunks = true, {}
			signs.clear(bufnr)
		else
			buffer.baseline = strip_carriage_returns(baseline, bufnr)
			render(bufnr)
		end
		if on_done then on_done() end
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

local function reload(on_current_done)
	for _, buffer in pairs(state) do
		buffer.baseline, buffer.outside_repository = nil, nil
	end
	local current = vim.api.nvim_get_current_buf()
	for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
		if vim.api.nvim_buf_is_loaded(bufnr) then
			load(bufnr, bufnr == current and on_current_done or nil)
		end
	end
end

local function current_file_directory()
	local path = path_of(vim.api.nvim_get_current_buf())
	return path ~= '' and vim.fs.dirname(path) or vim.fn.getcwd()
end

local function pick(title, args, lines, on_pick, size)
	fzf.run(vim.list_extend({ '--layout=reverse' }, args), on_pick, lines, {
		title = title,
		width = size.width,
		height = size.height,
		winhighlight = 'Normal:DiffWindow,FloatBorder:DiffWindowBorder,FloatTitle:DiffWindowBorder',
		winblend = 10,
	})
end

local COMMIT_FORMAT = "--format='%C(yellow)%h%Creset %s%n%an, %ar%n'"

local function commit_preview(show)
	local directory = vim.fn.shellescape(current_file_directory())
	return '--preview=git -C ' .. directory .. ' ' .. show .. ' --color=always ' .. COMMIT_FORMAT .. ' {1}'
end

local function stat_preview()
	return commit_preview('show --stat')
end

local function lines_preview(path, first, last)
	return commit_preview('log -n1 -L' .. first .. ',' .. last .. ':' .. vim.fn.shellescape(vim.fn.fnamemodify(path, ':t')))
end

local function set_base(revision, on_done)
	git.canonical(revision, current_file_directory(), function(canonical)
		if not canonical then
			return vim.notify('DiffBase: unknown revision ' .. revision, vim.log.levels.ERROR)
		end
		local bufnr = vim.api.nvim_get_current_buf()
		local snapshot = snapshot_of(bufnr)
		if snapshot then
			snapshot.base = canonical
			vim.b[bufnr].diff_snapshot = snapshot
			state[bufnr].baseline = nil
			load(bufnr, on_done)
		else
			base = canonical
			reload(on_done)
		end
		vim.cmd.redrawstatus()
	end)
end

local function complete_base(arglead)
	local revisions = git.revisions(current_file_directory())
	return vim.tbl_filter(function(rev) return rev:sub(1, #arglead) == arglead end, revisions)
end

local function ask_base(on_done)
	pick('diff base · now ' .. base_of(vim.api.nvim_get_current_buf()), { '--prompt=base> ' }, git.revisions(current_file_directory()), function(selected)
		set_base(selected[1], on_done)
	end, { width = 0.5, height = 0.4 })
end

local function jump(direction)
	if vim.wo.diff then
		return direction > 0 and ']c' or '[c'
	end

	local buffer = state[vim.api.nvim_get_current_buf()]
	local starts = hunks.starts(buffer and buffer.hunks or {})
	local target = jump_to.target(starts, vim.fn.line('.'), direction)

	if not target then
		vim.notify('no changes against ' .. base_of(vim.api.nvim_get_current_buf()))
	else
		vim.schedule(function()
			vim.api.nvim_win_set_cursor(0, { target, 0 })
			vim.cmd('normal! zvzz')
		end)
	end
	return '<Ignore>'
end

local function open_snapshot(path, revision)
	local name = vim.fn.fnamemodify(path, ':.') .. ' @ ' .. revision
	local existing = vim.fn.bufnr(name)
	if existing ~= -1 then return vim.cmd.buffer(existing) end

	git.baseline(path, revision, function(text)
		local bufnr = snapshot.create(name, path, text or '')
		vim.b[bufnr].diff_snapshot = { path = path, base = revision .. '^' }
		vim.cmd.buffer(bufnr)
		load(bufnr)
	end)
end

local function pick_commit(title, commits, on_done, preview)
	local args = {
		'--prompt=history> ', '--delimiter=\t', preview, '--preview-window=right,55%',
		'--expect=ctrl-o', '--header=enter: compare   ctrl-o: open file at commit',
	}
	local path = path_of(vim.api.nvim_get_current_buf())
	pick(title, args, commits, function(selected)
		local key, revision = selected[1], selected[2]:match('^%x+')
		if key == 'ctrl-o' then return open_snapshot(path, revision) end
		set_base(revision, on_done)
	end, { width = 0.85, height = 0.6 })
end

local function line_history(first, last, on_done)
	local bufnr = vim.api.nvim_get_current_buf()
	git.line_history(path_of(bufnr), base_of(bufnr), first, last, function(commits)
		if #commits == 0 then return vim.notify('no history for these lines') end
		local title = 'history of lines ' .. first .. '-' .. last .. ' · ' .. base_of(bufnr)
		pick_commit(title, commits, on_done, lines_preview(path_of(bufnr), first, last))
	end)
end

local function ask_history(hunk, on_done)
	if hunk.a_count == 0 then return vim.notify('no history, the hunk only adds') end
	line_history(hunk.a_start, hunk.a_start + hunk.a_count - 1, on_done)
end

local function open_hunk_window()
	local bufnr = vim.api.nvim_get_current_buf()
	local buffer = state[bufnr]
	local opened = buffer and buffer.baseline and hunk_window.open({
		baseline = buffer.baseline,
		text = buffer_text(bufnr),
		base = base_of(bufnr),
		change_base = function() ask_base(open_hunk_window) end,
		history = function(hunk) ask_history(hunk, open_hunk_window) end,
	})
	if not opened then vim.notify('no changes against ' .. base_of(bufnr)) end
end

local function file_history()
	local path = path_of(vim.api.nvim_get_current_buf())
	git.file_history(path, function(commits)
		if #commits == 0 then return vim.notify('no history for this file') end
		pick_commit('history of ' .. vim.fn.fnamemodify(path, ':t'), commits, open_hunk_window, stat_preview())
	end)
end

local function selection_history()
	local bufnr = vim.api.nvim_get_current_buf()
	local buffer = state[bufnr]
	local first, last = vim.fn.line('v'), vim.fn.line('.')
	if first > last then first, last = last, first end
	vim.cmd('normal! \27')
	if not (buffer and buffer.baseline) then return vim.notify('no history outside a repository') end

	local list = hunks.list(buffer.baseline, buffer_text(bufnr))
	local base_first, base_last = hunks.base_range(list, first, last)
	if not base_first then return vim.notify('no history, these lines are new') end
	line_history(base_first, base_last, open_hunk_window)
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

vim.api.nvim_create_autocmd({ 'FocusGained', 'ShellCmdPost', 'TermClose' }, { group = group, callback = function() reload() end })

vim.api.nvim_create_autocmd('VimEnter', { group = group, callback = function() reload() end })

vim.api.nvim_create_user_command('DiffBase', function(opts)
	if opts.args == '' then
		return vim.notify('diff base: ' .. base_of(vim.api.nvim_get_current_buf()))
	end
	set_base(opts.args)
end, {
	nargs = '?',
	complete = complete_base,
	desc = 'Revision the change signs compare against',
})

vim.keymap.set('n', ']c', function() return jump(1) end, { expr = true, desc = 'Next change' })
vim.keymap.set('n', '[c', function() return jump(-1) end, { expr = true, desc = 'Previous change' })
vim.keymap.set('n', '<leader>hp', open_hunk_window, { desc = 'Hunk window' })
vim.keymap.set('n', '<leader>hh', file_history, { desc = 'File history' })
vim.keymap.set('x', '<leader>hh', selection_history, { desc = 'History of the selection' })
vim.api.nvim_create_user_command('DiffHistory', file_history, { desc = 'Commits that touched this file' })
vim.api.nvim_create_user_command('DiffOpen', function(opts)
	open_snapshot(path_of(vim.api.nvim_get_current_buf()), opts.args)
end, { nargs = 1, complete = complete_base, desc = 'Open this file as it was at a revision' })

return {
	base = base_of,
	in_repository = function(bufnr)
		local buffer = state[bufnr]
		return buffer ~= nil and not buffer.outside_repository
	end,
	complete = complete_base,
}
