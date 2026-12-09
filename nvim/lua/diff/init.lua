local git = require('diff.git')
local hunks = require('diff.hunks')
local jump_to = require('diff.jump')
local pickers = require('diff.pickers')
local quickfix = require('diff.quickfix')
local commit_window = require('diff.commit_window')
local hunk_window = require('diff.hunk_window')
local inline = require('diff.inline')
local side_by_side = require('diff.side_by_side')
local signs = require('diff.signs')
local snapshot = require('diff.snapshot')
local shortcuts = require('shortcuts')

local base = 'HEAD'
local state = {}

local DEBOUNCE_MS = 150

local function is_file_buffer(bufnr)
	if not vim.api.nvim_buf_is_valid(bufnr) then return false end
	if vim.b[bufnr].diff_path then return true end
	return vim.bo[bufnr].buftype == '' and vim.api.nvim_buf_get_name(bufnr) ~= ''
end

local function path_of(bufnr)
	return vim.b[bufnr].diff_path or vim.api.nvim_buf_get_name(bufnr)
end

local function base_of(bufnr)
	return vim.b[bufnr or 0].diff_base or base
end

local labels = { HEAD = { text = 'HEAD' }, index = { text = 'staged' } }

local function label(revision)
	return labels[revision] or { text = revision }
end

local function comparison(bufnr)
	bufnr = bufnr or 0
	local commit, against = vim.b[bufnr].diff_commit, base_of(bufnr)
	local left = commit and label(commit).text or 'disk'
	local right = commit and against == commit .. '^' and { text = 'its parent' } or label(against)
	return { left = left, right = right.text, age = right.age, default = against == 'HEAD' }
end

local function sides(bufnr)
	local c = comparison(bufnr)
	return c.left .. ' ⇄ ' .. c.right
end

local function learn_label(revision, on_done)
	if labels[revision] or not revision:match('^%x+$') then return on_done() end
	git.describe(path_of(0), revision, function(described)
		labels[revision] = described or { text = revision }
		on_done()
	end)
end

local function current_directory()
	return vim.fs.dirname(path_of(0))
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

	local text = buffer_text(bufnr)
	buffer.hunks = hunks.list(buffer.baseline, text)
	signs.place(bufnr, hunks.signs(buffer.hunks))
	if buffer.inline then inline.draw(bufnr, hunks.inline(buffer.hunks, buffer.baseline, text)) end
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
			inline.clear(bufnr)
		else
			buffer.baseline = strip_carriage_returns(baseline, bufnr)
			render(bufnr)
		end
		side_by_side.refresh(bufnr)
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

local function set_base(revision, on_done)
	git.canonical(revision, current_directory(), function(canonical)
		if not canonical then
			return vim.notify('DiffBase: unknown revision ' .. revision, vim.log.levels.ERROR)
		end
		learn_label(canonical, function()
			local bufnr = vim.api.nvim_get_current_buf()
			if vim.b[bufnr].diff_base then
				vim.b[bufnr].diff_base = canonical
				load(bufnr, on_done)
			else
				base = canonical
				reload(on_done)
			end
			vim.cmd.redrawstatus()
		end)
	end)
end

local function complete_base(arglead)
	local revisions = git.revisions(current_directory())
	return vim.tbl_filter(function(rev) return rev:sub(1, #arglead) == arglead end, revisions)
end

local function ask_base(on_done)
	local title = 'compare disk with · now ' .. comparison().right
	pickers.revision(title, git.revisions(current_directory()), function(revision)
		set_base(revision, on_done)
	end)
end

local function jump(direction)
	if vim.wo.diff then
		return direction > 0 and ']c' or '[c'
	end

	local buffer = state[vim.api.nvim_get_current_buf()]
	local starts = hunks.starts(buffer and buffer.hunks or {})
	local target = jump_to.target(starts, vim.fn.line('.'), direction)

	if not target then
		vim.notify('no changes, ' .. sides())
	else
		vim.schedule(function()
			vim.api.nvim_win_set_cursor(0, { target, 0 })
			vim.cmd('normal! zvzz')
		end)
	end
	return '<Ignore>'
end

local show_commit

local function open_snapshot(path, revision, on_close)
	git.describe(path, revision, function(described)
		if not described then return vim.notify('no commit ' .. revision) end
		local hash = described.text:match('^%x+')
		labels[hash] = described

		local name = vim.fn.fnamemodify(path, ':.') .. ' @ ' .. hash
		local existing = vim.fn.bufnr(name)
		if existing ~= -1 then return vim.cmd.buffer(existing) end

		git.baseline(path, hash, function(text)
			local bufnr = snapshot.create(name, path, text or '', on_close)
			vim.b[bufnr].diff_path, vim.b[bufnr].diff_commit, vim.b[bufnr].diff_base = path, hash, hash .. '^'
			vim.keymap.set('n', 'f', function() show_commit(hash) end, { buffer = bufnr, nowait = true })
			vim.cmd.buffer(bufnr)
			load(bufnr)
		end)
	end)
end

show_commit = function(revision)
	if revision == 'index' then return vim.notify('the index is not a commit') end
	git.commit(path_of(0), revision, function(commit)
		if not commit then return vim.notify('no commit ' .. revision) end
		commit_window.open(commit, {
			open = function(path, hash) open_snapshot(path, hash, function() show_commit(hash) end) end,
			set_base = set_base,
		})
	end)
end

local function project_log()
	local path = path_of(0)
	git.log(path, function(commits)
		if #commits == 0 then return vim.notify('no commits here') end
		pickers.log('log', commits, pickers.stat_preview(current_directory()), function(_, revision)
			show_commit(revision)
		end)
	end)
end

local function pick_commit(title, commits, preview, on_done)
	local path = path_of(0)
	pickers.commit(title, commits, preview, function(key, revision)
		if key == 'ctrl-o' then return open_snapshot(path, revision) end
		set_base(revision, on_done)
	end)
end

local function line_history(first, last, on_done)
	local path, from = path_of(0), base_of(0)
	git.line_history(path, from, first, last, function(commits)
		if #commits == 0 then return vim.notify('no history for these lines') end
		local title = 'history of lines ' .. first .. '-' .. last .. ' · ' .. from
		local preview = pickers.lines_preview(current_directory(), vim.fn.fnamemodify(path, ':t'), git.commit_of(from), first, last)
		pick_commit(title, commits, preview, on_done)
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
		comparison = sides(bufnr),
		change_base = function() ask_base(open_hunk_window) end,
		history = function(hunk) ask_history(hunk, open_hunk_window) end,
		files = function() show_commit(base_of(bufnr)) end,
	})
	if not opened then vim.notify('no changes, ' .. sides(bufnr)) end
end

local function base_text(bufnr)
	local buffer = state[bufnr]
	if buffer and buffer.baseline then return buffer.baseline, comparison(bufnr).right end
end

local function toggle_side_by_side()
	if side_by_side.close() then return end
	if not base_text(vim.api.nvim_get_current_buf()) then return vim.notify('no base for this buffer') end
	side_by_side.open(base_text)
end

local function toggle_inline()
	local bufnr = vim.api.nvim_get_current_buf()
	local buffer = state[bufnr]
	if not (buffer and buffer.baseline) then return vim.notify('no base for this buffer') end
	buffer.inline = not buffer.inline
	if not buffer.inline then return inline.clear(bufnr) end
	render(bufnr)
	if #buffer.hunks == 0 then vim.notify('no changes, ' .. sides(bufnr)) end
end

local function changes()
	local bufnr = vim.api.nvim_get_current_buf()
	local directory = is_file_buffer(bufnr) and current_directory() or vim.fn.getcwd()
	local against = 'disk ⇄ ' .. label(base).text
	git.changes(directory, base, function(found)
		if not found then return vim.notify('no repository here') end
		if #found.files == 0 then return vim.notify('no changes, ' .. against) end
		local title = 'changes · ' .. against
		pickers.changes(title, found, git.compared_with(base), function(files) quickfix.list(title, files) end)
	end)
end

local function file_history()
	local path = path_of(0)
	local name = vim.fs.basename(path)
	git.file_history(path, function(commits)
		if #commits == 0 then return vim.notify('no history for this file') end
		pick_commit('history of ' .. name, commits, pickers.stat_preview(current_directory(), name), open_hunk_window)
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

vim.api.nvim_create_autocmd({ 'VimEnter', 'FocusGained', 'ShellCmdPost', 'TermClose' }, {
	group = group,
	callback = function() reload() end,
})

vim.api.nvim_create_user_command('DiffBase', function(opts)
	if opts.args == '' then
		return vim.notify(sides())
	end
	set_base(opts.args)
end, {
	nargs = '?',
	complete = complete_base,
	desc = 'Revision the change signs compare against',
})

vim.keymap.set('n', ']c', function() return jump(1) end, { expr = true, desc = 'Next change' })
vim.keymap.set('n', '[c', function() return jump(-1) end, { expr = true, desc = 'Previous change' })
shortcuts.entry('git', ']c [c', 'next / previous change')
vim.keymap.set('n', '<leader>hp', open_hunk_window, { desc = 'Hunk window' })
shortcuts.entry('git', '<leader>hp', 'hunk window')
vim.keymap.set('n', '<leader>hd', toggle_side_by_side, { desc = 'Side by side with the base' })
shortcuts.entry('git', '<leader>hd', 'side by side with the base')
vim.keymap.set('n', '<leader>hv', toggle_inline, { desc = 'Inline view' })
shortcuts.entry('git', '<leader>hv', 'inline view: the changes shown in the buffer, on / off')
vim.keymap.set('n', '<leader>hc', changes, { desc = 'Changes' })
shortcuts.entry('git', '<leader>hc', 'changes: the files that differ from the base')
vim.keymap.set('n', '<leader>hh', file_history, { desc = 'File history' })
vim.keymap.set('x', '<leader>hh', selection_history, { desc = 'History of the selection' })
shortcuts.entry('git', '<leader>hh', 'buffer history, or line history of a selection')
vim.keymap.set('n', '<leader>hl', project_log, { desc = 'Project log' })
shortcuts.entry('git', '<leader>hl', 'project log')
vim.api.nvim_create_user_command('DiffHistory', file_history, { desc = 'Commits that touched this file' })
vim.api.nvim_create_user_command('DiffLog', project_log, { desc = 'Every commit, newest first' })
vim.api.nvim_create_user_command('DiffChanges', changes, { desc = 'Files that differ from the base' })
vim.api.nvim_create_user_command('DiffInline', toggle_inline, { desc = 'Show the changes in the buffer, on / off' })
vim.api.nvim_create_user_command('DiffCommit', function(opts)
	show_commit(opts.args)
end, { nargs = 1, complete = complete_base, desc = 'Files a commit touched' })
vim.api.nvim_create_user_command('DiffOpen', function(opts)
	open_snapshot(path_of(0), opts.args)
end, { nargs = 1, complete = complete_base, desc = 'Open this file as it was at a revision' })

return {
	base = base_of,
	comparison = comparison,
	in_repository = function(bufnr)
		local buffer = state[bufnr]
		return buffer ~= nil and not buffer.outside_repository
	end,
}
